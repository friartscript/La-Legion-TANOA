params ["_ctx"];
_ctx params ["_cam", "_heli", "_destPos", "_startPos", "_allUnits", "_t0", "_helipad", "_ppColor", "_ppGrain", "_lzASL", "_ppBlurIntro", "_inboundDir", "_heliHeading"];

if (isServer && {!isNull (driver _heli)}) then { (driver _heli) action ["LandGearUp", _heli]; };

missionNamespace setVariable ["LL_p5_t0", _t0 + 39.42];
missionNamespace setVariable ["LL_intro_pathT0", _t0 + 39.42];
missionNamespace setVariable ["LL_intro_lzASL", _lzASL];

if (hasInterface) then {
    private _midPos = _destPos getPos [180, _inboundDir];
    private _midASL = [_midPos select 0, _midPos select 1, (_lzASL select 2) + 43];
    private _camGround5 = [_destPos, 62, 78, _midASL, 1.6, (_inboundDir + 305) % 360, 30] call LL_fnc_camGroundSpot;

    missionNamespace setVariable ["LL_p5_baseASL", _camGround5];
    [_cam, _camGround5, (getPosASLVisual _heli) vectorAdd [0, 0, 0.6], 0.30] call LL_fnc_camSnap;
};

private _ehPlan5 = addMissionEventHandler ["EachFrame", {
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

    private _baseASL = missionNamespace getVariable ["LL_p5_baseASL", []];
    if (count _baseASL < 3) exitWith {};

    private _start = missionNamespace getVariable ["LL_p5_t0", diag_tickTime];
    private _prog = (((diag_tickTime - _start) / 12.35) max 0) min 1;

    private _tgtASL = (getPosASLVisual _heli) vectorAdd [0, 0, 0.6];
    private _fov = 0.30 + (_prog * 0.10);

    [_cam, _baseASL, _tgtASL, _fov] call LL_fnc_camSnap;
}];

[] spawn {
    sleep 1.0;
    [
        format [
            "<t align='center'>" +
            "<t size='0.95' color='#94A3B8' font='PuristaLight'>%1</t><br/>" +
            "<t size='0.55'><t color='#1E88E5'>■ </t><t color='#FFFFFF'>■ </t><t color='#E53935'>■</t></t>" +
            "</t>",
            localize "STR_LL_Intro_CreatedBy"
        ],
        -1, 0.76, 6.5, 0.8, 0, 790
    ] spawn BIS_fnc_dynamicText;
};

waitUntil { sleep 0.01; (diag_tickTime - _t0) >= 51.77 };
removeMissionEventHandler ["EachFrame", _ehPlan5];

[_ctx] call LL_fnc_intro_F;
