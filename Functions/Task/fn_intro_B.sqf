params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

missionNamespace setVariable ["LL_cam_obj", _cam];
missionNamespace setVariable ["LL_cam_target", _heli];
missionNamespace setVariable ["LL_p2_t0", _t0 + 10.11];

if (hasInterface) then {
    [_cam, _heli, [15, 14, -3.2], [0, 0.8, 0.5], 0.46] call LL_fnc_camRig;
};

private _ehPlan2 = addMissionEventHandler ["EachFrame", {
    private _cam = missionNamespace getVariable ["LL_cam_obj", objNull];
    private _heli = missionNamespace getVariable ["LL_cam_target", objNull];
    if (isNull _cam || isNull _heli) exitWith {};

    private _start = missionNamespace getVariable ["LL_p2_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 9.37) max 0) min 1;

    private _off = [15 + (_prog * 3), 14 - (_prog * 16), -3.2 + (_prog * 2.0)];
    private _tgtOff = [0, 0.8, 0.5];
    private _fov = 0.46 + (_prog * 0.04);

    [_cam, _heli, _off, _tgtOff, _fov] call LL_fnc_camRig;
}];

[] spawn {
    sleep 0.6;
    [
        format [
            "<t align='center'><t size='1.6' font='PuristaBold' shadow='2'><t color='#000091'>LA LÉ</t><t color='#FFFFFF'>GION [French</t><t color='#E1000F'>Point]</t></t><br/><t size='0.8' font='PuristaMedium' color='#FFFFFF' shadow='2'>%1</t></t>",
            localize "STR_LL_Mission_Subtitle"
        ],
        -1, 0.14, 6.8, 0.8, 0, 790
    ] spawn BIS_fnc_dynamicText;
};

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 19.48 };
removeMissionEventHandler ["EachFrame", _ehPlan2];

call LL_fnc_camReset;

[_ctx] call LL_fnc_intro_C;
