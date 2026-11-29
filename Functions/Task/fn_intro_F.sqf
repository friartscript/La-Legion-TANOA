params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

if (isServer && {!isNull (driver _heli)}) then { (driver _heli) action ["LandGearUp", _heli]; };

missionNamespace setVariable ["LL_p6_t0", _t0 + 51.77];

if (hasInterface) then {
    private _midPos = _destPos getPos [40, _inboundDir];
    private _midASL = [_midPos select 0, _midPos select 1, (_lzASL select 2) + 22];
    private _camGround6 = [_destPos, 40, 52, _midASL, 1.2, (_inboundDir + 240) % 360, 30] call LL_fnc_camGroundSpot;

    missionNamespace setVariable ["LL_p6_baseASL", _camGround6];
    [_cam, _camGround6, (getPosASLVisual _heli) vectorAdd [0, 0, 0.4], 0.55] call LL_fnc_camSnap;
};

private _ehPlan6 = addMissionEventHandler ["EachFrame", {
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

    private _baseASL = missionNamespace getVariable ["LL_p6_baseASL", []];
    if (count _baseASL < 3) exitWith {};

    private _start = missionNamespace getVariable ["LL_p6_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 9.56) max 0) min 1;

    private _wantASL = [
        (_baseASL select 0) + (_prog * 1.2 * sin (_inboundDir + 330)),
        (_baseASL select 1) + (_prog * 1.2 * cos (_inboundDir + 330)),
        (_baseASL select 2) + (_prog * 0.15)
    ];
    private _tgtASL = (getPosASLVisual _heli) vectorAdd [0, 0, 0.4];
    private _fov = 0.55 - (_prog * 0.05);

    [_cam, _wantASL, _tgtASL, _fov] call LL_fnc_camSnap;
}];

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 61.33 };
removeMissionEventHandler ["EachFrame", _ehPlan6];

[_ctx] call LL_fnc_intro_G;
