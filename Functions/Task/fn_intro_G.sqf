params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

if (isServer) then {
    [_heli] spawn {
        params ["_h"];
        for "_i" from 1 to 6 do {
            if (!isNull _h && {!isNull (driver _h)}) then {
                (driver _h) action ["LandGear", _h];
            };
            sleep 0.5;
        };
    };
};

missionNamespace setVariable ["LL_p7_t0", _t0 + 61.33];

if (hasInterface) then {
    private _hoverASL = [_destPos select 0, _destPos select 1, (_lzASL select 2) + 10];
    private _camGround7 = [_destPos, 34, 42, _hoverASL, 1.0, (_inboundDir + 195) % 360, 24] call LL_fnc_camGroundSpot;

    missionNamespace setVariable ["LL_p7_baseASL", _camGround7];
    [_cam, _camGround7, (getPosASLVisual _heli) vectorAdd [0, 0, 0.5], 0.56] call LL_fnc_camSnap;
};

private _ehPlan7 = addMissionEventHandler ["EachFrame", {
    private _cam = missionNamespace getVariable ["LL_cam_obj", objNull];
    private _heli = missionNamespace getVariable ["LL_cam_target", objNull];
    if (isNull _heli) exitWith {};

    private _destPos = missionNamespace getVariable ["MISSION_intro_lz", [0,0,0]];
    private _lzASL = missionNamespace getVariable ["LL_intro_lzASL", [0,0,0]];
    private _inboundDir = missionNamespace getVariable ["LL_intro_inboundDir", 0];
    private _heliHeading = missionNamespace getVariable ["LL_intro_heliHeading", 180];
    private _pathT0 = missionNamespace getVariable ["LL_intro_pathT0", diag_tickTime];

    if (isServer) then {
        [_heli, diag_tickTime - _pathT0, _destPos, _lzASL, _inboundDir, _heliHeading] call LL_fnc_introHeliStep;
    };

    if (isNull _cam) exitWith {};

    private _baseASL = missionNamespace getVariable ["LL_p7_baseASL", []];
    if (count _baseASL < 3) exitWith {};

    private _start = missionNamespace getVariable ["LL_p7_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 10.23) max 0) min 1;

    private _wantASL = [
        (_baseASL select 0) + (_prog * 1.0 * sin (_inboundDir + 285)),
        (_baseASL select 1) + (_prog * 1.0 * cos (_inboundDir + 285)),
        (_baseASL select 2) + (_prog * 0.1)
    ];
    private _tgtASL = (getPosASLVisual _heli) vectorAdd [0, 0, 0.5];
    private _fov = 0.56 - (_prog * 0.06);

    [_cam, _wantASL, _tgtASL, _fov] call LL_fnc_camSnap;
}];

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 71.56 };
removeMissionEventHandler ["EachFrame", _ehPlan7];

[_ctx] call LL_fnc_intro_H;
