params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

if (isServer) then {
    _heli flyInHeight 45;
    _heli limitSpeed 105;
};

missionNamespace setVariable ["LL_p4_t0", _t0 + 30.03];

if (hasInterface) then {
    private _hASL = getPosASLVisual _heli;
    private _hDir = getDirVisual _heli;
    private _spd = ((vectorMagnitude (velocity _heli)) min 40) max 22;
    private _ahead = _spd * 0.9 * 6.4;
    private _camASL = [
        (_hASL select 0) + (sin _hDir * _ahead) + (sin (_hDir + 90) * 105),
        (_hASL select 1) + (cos _hDir * _ahead) + (cos (_hDir + 90) * 105),
        (_hASL select 2) - 4
    ];
    _camASL = [_camASL, _hASL, [_heli], 6] call LL_fnc_safeCamPos;
    missionNamespace setVariable ["LL_p4_camASL", _camASL];

    [_cam, _camASL, _hASL vectorAdd [0, 0, 0.3], 0.52] call LL_fnc_camSnap;
};

private _ehPlan4 = addMissionEventHandler ["EachFrame", {
    private _cam = missionNamespace getVariable ["LL_cam_obj", objNull];
    private _heli = missionNamespace getVariable ["LL_cam_target", objNull];
    if (isNull _cam || isNull _heli) exitWith {};

    private _camASL = missionNamespace getVariable ["LL_p4_camASL", []];
    if (count _camASL < 3) exitWith {};

    private _start = missionNamespace getVariable ["LL_p4_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 9.39) max 0) min 1;

    private _tgtASL = (getPosASLVisual _heli) vectorAdd [0, 0, 0.3];
    private _fov = 0.52 + (_prog * 0.06);

    [_cam, _camASL, _tgtASL, _fov] call LL_fnc_camSnap;
}];

[] spawn {
    sleep 0.8;
    [
        format [
            "<t align='center'>" +
            "<t size='1.25' color='#FFFFFF' font='PuristaMedium'>%1</t><br/>" +
            "<t size='0.85' color='#94A3B8' font='PuristaLight'>%2</t><br/>" +
            "<t size='0.55'><t color='#1E88E5'>━━━━ </t><t color='#FFFFFF'>━━━━ </t><t color='#E53935'>━━━━</t></t>" +
            "</t>",
            toUpper (localize "STR_LL_Intro_Theatre"),
            toUpper (localize "STR_LL_Intro_TheatreDetail")
        ],
        -1, 0.18, 6.2, 0.8, 0, 790
    ] spawn BIS_fnc_dynamicText;
};

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 39.42 };
removeMissionEventHandler ["EachFrame", _ehPlan4];

[_ctx] call LL_fnc_intro_E;
