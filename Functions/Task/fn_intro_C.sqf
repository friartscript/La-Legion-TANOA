params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

if (isServer) then {
    _heli flyInHeight 65;
    _heli limitSpeed 135;
};

missionNamespace setVariable ["LL_p3_t0", _t0 + 19.48];

if (hasInterface) then {
    [_cam, _heli, [-13, -21, 1.0], [0, 2.0, 0.6], 0.50] call LL_fnc_camRig;
};

private _ehPlan3 = addMissionEventHandler ["EachFrame", {
    private _cam = missionNamespace getVariable ["LL_cam_obj", objNull];
    private _heli = missionNamespace getVariable ["LL_cam_target", objNull];
    if (isNull _cam || isNull _heli) exitWith {};

    private _start = missionNamespace getVariable ["LL_p3_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 10.55) max 0) min 1;

    private _off = [-13 - (_prog * 4), -21 + (_prog * 10), 1.0 + (_prog * 2.0)];
    private _tgtOff = [0, 2.0, 0.6];
    private _fov = 0.50 - (_prog * 0.06);

    [_cam, _heli, _off, _tgtOff, _fov] call LL_fnc_camRig;
}];

[] spawn {
    sleep 0.8;
    [
        format [
            "<t align='center'>" +
            "<t size='1.20' color='#E5B729' font='PuristaMedium'>%1</t><br/>" +
            "<t size='0.55'><t color='#1E88E5'>━━━━ </t><t color='#FFFFFF'>━━━━ </t><t color='#E53935'>━━━━</t></t>" +
            "</t>",
            toUpper (localize "STR_LL_Intro_Presents")
        ],
        -1, 0.72, 6.2, 0.8, 0, 790
    ] spawn BIS_fnc_dynamicText;
};

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 30.03 };
removeMissionEventHandler ["EachFrame", _ehPlan3];

[_ctx] call LL_fnc_intro_D;
