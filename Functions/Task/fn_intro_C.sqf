params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

call LL_fnc_camReset;

if (isServer) then {
    _heli flyInHeight 65;
    _heli limitSpeed 135;
};

missionNamespace setVariable ["LL_p3_t0", _t0 + 19.48];

private _ehPlan3 = addMissionEventHandler ["EachFrame", {
    private _cam = missionNamespace getVariable ["LL_cam_obj", objNull];
    private _heli = missionNamespace getVariable ["LL_cam_target", objNull];
    if (isNull _cam || isNull _heli) exitWith {};

    private _start = missionNamespace getVariable ["LL_p3_t0", diag_tickTime];
    private _elapsed = diag_tickTime - _start;
    private _prog = (_elapsed / 10.55) min 1;
    private _smooth = _prog * _prog * (3 - 2 * _prog);

    private _hASL = getPosASLVisual _heli;
    private _hDir = getDirVisual _heli;
    private _angle = _hDir + 155 - (_smooth * 25);
    private _dist = 30 + (_smooth * 8);
    private _wantASL = [
        (_hASL select 0) + (sin _angle * _dist),
        (_hASL select 1) + (cos _angle * _dist),
        (_hASL select 2) - 8 + (_smooth * 4)
    ];
    private _tgtASL = AGLToASL (_heli modelToWorldVisual [0, 1, 1.0]);
    private _fov = 0.62 - (_smooth * 0.06);

    [_cam, _wantASL, _tgtASL, _fov] call LL_fnc_camApply;
}];

if (hasInterface) then { cutText ["", "BLACK IN", 0.5]; };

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

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 29.63 };
if (hasInterface) then { cutText ["", "BLACK OUT", 0.4]; };
waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 30.03 };
removeMissionEventHandler ["EachFrame", _ehPlan3];

call LL_fnc_camReset;

[_ctx] spawn LL_fnc_intro_D;