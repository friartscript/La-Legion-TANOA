if (!isServer) exitWith {};

params [
    ["_locMarker", "", [""]]
];

if (_locMarker == "" || { !(_locMarker in allMapMarkers) }) exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
    false
};

private _centerPos = getMarkerPos _locMarker;
private _radius = (markerSize _locMarker) select 0;
if (_radius == 0) then { _radius = 250; };
private _nearHelipads = nearestObjects [_centerPos, ["Land_HelipadEmpty_F"], _radius];
private _nearLogics = nearestObjects [_centerPos, ["Logic"], _radius];

private _usedPositions = missionNamespace getVariable ["LL_g_usedTaskPos", []];
private _validSpawnPoints = (_nearLogics + _nearHelipads) select {
    private _candidate = _x;
    !(_candidate getVariable ["LL_logic_occupied", false]) &&
    { (_usedPositions findIf { _x distance2D _candidate < 20 }) == -1 }
};

private _hvtPos = +_centerPos;
private _hvtDir = random 360;
private _otherLogics = [];
private _sitePrimary = missionNamespace getVariable [format ["LL_g_sitePrimaryPos_%1", _locMarker], []];

if (count _sitePrimary == 3) then {
    _hvtPos = +_sitePrimary;
    private _primaryMatches = _validSpawnPoints select { (getPosATL _x) distance2D _hvtPos < 2 };
    if (count _primaryMatches > 0) then {
        private _pl = _primaryMatches select 0;
        _pl setVariable ["LL_logic_occupied", true];
        _hvtDir = _pl getVariable ["LL_spot_dir", getDir _pl];
    };
    _otherLogics = (_validSpawnPoints select { (getPosATL _x) distance2D _hvtPos > 2 }) call BIS_fnc_arrayShuffle;
} else {
    if (count _validSpawnPoints > 0) then {
        private _shuffled = _validSpawnPoints call BIS_fnc_arrayShuffle;
        private _chosenLogic = _shuffled select 0;
        _chosenLogic setVariable ["LL_logic_occupied", true];
        _hvtPos = getPosATL _chosenLogic;
        _hvtDir = _chosenLogic getVariable ["LL_spot_dir", getDir _chosenLogic];
        _otherLogics = _shuffled select [1, (count _shuffled - 1)];
    } else {
        _hvtPos = [_centerPos, 35, (_radius min 120), -1, 360, 2.5, 0.90] call LL_fnc_findSafeLandPos;
    };
};

private _nearBldgHVT = nearestBuilding _hvtPos;
private _hvtIndoor = false;
if (!isNull _nearBldgHVT && { _hvtPos distance2D _nearBldgHVT < 35 }) then {
    private _cfgHVT = configFile >> "CfgVehicles" >> (typeOf _nearBldgHVT);
    private _doorsHVT = if (isClass _cfgHVT) then { getNumber (_cfgHVT >> "numberOfDoors") } else { 0 };
    private _refHvt = [_hvtPos, _nearBldgHVT] call LL_fnc_findIndoorSpot;
    _refHvt params ["_refPos", "_openDir", "_minClr", "_avgClr", "_hasRoof"];

    private _isSealedHVT = (_minClr < 0.48);
    if (!_isSealedHVT && { _doorsHVT == 0 }) then {
        private _hasExitHVT = false;
        private _spASLHVT = ATLToASL [_refPos select 0, _refPos select 1, (_refPos select 2) + 1.0];
        for "_deg" from 0 to 315 step 45 do {
            private _outASLHVT = ATLToASL [
                (_refPos select 0) + (sin _deg * 8),
                (_refPos select 1) + (cos _deg * 8),
                (_refPos select 2) + 1.0
            ];
            if (!lineIntersects [_spASLHVT, _outASLHVT]) exitWith { _hasExitHVT = true; };
        };
        _isSealedHVT = !_hasExitHVT;
    };

    if (_isSealedHVT) then {
        private _altPtHVT = objNull;
        private _altRefHVT = [];
        {
            private _cPosHVT = getPosATL _x;
            private _cBldgHVT = nearestBuilding _cPosHVT;
            private _cDoorsHVT = if (!isNull _cBldgHVT) then { getNumber (configFile >> "CfgVehicles" >> (typeOf _cBldgHVT) >> "numberOfDoors") } else { 0 };
            if (_cDoorsHVT > 0) then {
                private _candRef = [_cPosHVT, _cBldgHVT] call LL_fnc_findIndoorSpot;
                if ((_candRef select 2) >= 0.48) exitWith {
                    _altPtHVT = _x;
                    _altRefHVT = _candRef;
                };
            };
        } forEach _validSpawnPoints;

        if (!isNull _altPtHVT) then {
            _altPtHVT setVariable ["LL_logic_occupied", true];
            _hvtPos = _altRefHVT select 0;
            _hvtDir = _altRefHVT select 1;
            _hvtIndoor = _altRefHVT select 4;
            _nearBldgHVT = nearestBuilding _hvtPos;
            _doorsHVT = if (!isNull _nearBldgHVT) then { getNumber (configFile >> "CfgVehicles" >> (typeOf _nearBldgHVT) >> "numberOfDoors") } else { 0 };
        } else {
            _hvtPos = [_centerPos, 15, 70, -1, 360, 2.5, 0.90] call LL_fnc_findSafeLandPos;
            _hvtPos set [2, 0.05];
            _hvtIndoor = false;
        };
    } else {
        _hvtPos = _refPos;
        _hvtDir = _openDir;
        _hvtIndoor = _hasRoof;
    };

    if (!isNull _nearBldgHVT && { _doorsHVT > 0 }) then {
        for "_d" from 1 to _doorsHVT do {
            _nearBldgHVT setVariable [format ["bis_disabled_Door_%1", _d], 0, true];
        };
    };
} else {
    _hvtPos set [2, 0.05];
};

_usedPositions pushBack _hvtPos;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

private _allGuards = [];
private _allGroups = [];
private _fEnemyClasses = (missionNamespace getVariable ["MISSION_EnemyClasses_Female", []]) select { isClass (configFile >> "CfgVehicles" >> _x) };

private _sentinelLogics = _otherLogics select [0, 4];
{
    private _sPos = getPosATL _x;
    private _sDir = _x getVariable ["LL_spot_dir", random 360];
    if (surfaceIsWater _sPos) then {
        _sPos = [_hvtPos, 15, 35, -1, 360, 2.0, 0.88] call LL_fnc_findSafeLandPos;
    } else {
        private _sBldg = nearestBuilding _sPos;
        if (!isNull _sBldg && { _sPos distance2D _sBldg < 25 }) then {
            private _sRef = [_sPos, _sBldg] call LL_fnc_findIndoorSpot;
            if ((_sRef select 2) >= 0.45) then {
                _sPos = _sRef select 0;
                _sDir = _sRef select 1;
            } else {
                _sPos = [_hvtPos, 14, 35, -1, 360, 2.0, 0.88] call LL_fnc_findSafeLandPos;
            };
        } else {
            _sPos set [2, 0.05];
        };
    };

    private _sGrp = createGroup [east, true];
    _sGrp setBehaviour "SAFE";
    _sGrp setCombatMode "WHITE";
    _allGroups pushBack _sGrp;

    private _isSentinelFemale = (random 1) < 0.20 && { count _fEnemyClasses > 0 };
    private _sClass = "O_G_Soldier_F";
    if (_isSentinelFemale) then {
        private _picked = selectRandom _fEnemyClasses;
        if (!isNil "_picked" && { _picked != "" }) then {
            _sClass = _picked;
        };
    };
    private _sentinel = _sGrp createUnit [_sClass, _sPos, [], 0, "CAN_COLLIDE"];
    [_sentinel] joinSilent _sGrp;
    _sentinel setVariable ["not_Random", true, true];
    _sentinel setPosATL _sPos;
    _sentinel setDir _sDir;
    _sentinel disableAI "MOVE";
    _sentinel allowDamage false;
    [_sentinel] spawn {
        params ["_u"];
        sleep 3;
        if (!isNull _u) then { _u allowDamage true; };
    };
    [_sentinel, _isSentinelFemale, true] call LL_fnc_applyTakistaniIdentity;

    _allGuards pushBack _sentinel;
    sleep 0.15;
} forEach _sentinelLogics;

private _hvtPatrolConfigs = [
    [3, 25, 58, 0, "SAFE"],
    [3, 62, 115, 120, "SAFE"],
    [3, 120, 195, 240, "AWARE"]
];

private _patrolRes = [_hvtPos, _hvtPatrolConfigs, "WHITE", 0.15, ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F"], true] call LL_fnc_spawnEnemyPatrols;
_allGuards append (_patrolRes select 0);
_allGroups append (_patrolRes select 1);

private _bgGrp = createGroup [east, true];
_bgGrp setBehaviour "SAFE";
_bgGrp setCombatMode "WHITE";
_allGroups pushBack _bgGrp;

private _bgSpots = [];
if (_hvtIndoor && { !isNull _nearBldgHVT }) then {
    private _bPosCand = (_nearBldgHVT buildingPos -1) call BIS_fnc_arrayShuffle;
    {
        if (count _bgSpots >= 2) exitWith {};
        if (_x distance2D _hvtPos >= 2.2) then {
            private _bRef = [_x, _nearBldgHVT] call LL_fnc_findIndoorSpot;
            if ((_bRef select 2) >= 0.45) then {
                _bgSpots pushBack [_bRef select 0, _bRef select 1];
            };
        };
    } forEach _bPosCand;
};

private _bgNeed = 3 - (count _bgSpots);
if (_bgNeed > 0) then {
    private _baseAng = random 360;
    for "_b" from 0 to (_bgNeed - 1) do {
        private _dirOut = (_baseAng + (_b * (360 / _bgNeed))) % 360;
        private _outPos = [_hvtPos, 7, 16, _dirOut, 65, 2.0, 0.88] call LL_fnc_findSafeLandPos;
        _outPos set [2, 0.05];
        _bgSpots pushBack [_outPos, _hvtPos getDir _outPos];
    };
};

{
    _x params ["_bgPos", "_bgDir"];
    private _isBgFemale = (random 1) < 0.15 && { count _fEnemyClasses > 0 };
    private _bgClass = "O_G_Soldier_F";
    if (_isBgFemale) then {
        private _picked = selectRandom _fEnemyClasses;
        if (!isNil "_picked" && { _picked != "" }) then {
            _bgClass = _picked;
        };
    };
    private _bg = _bgGrp createUnit [_bgClass, _bgPos, [], 0, "CAN_COLLIDE"];
    [_bg] joinSilent _bgGrp;
    _bg setVariable ["not_Random", true, true];
    _bg setPosATL _bgPos;
    _bg setDir _bgDir;
    _bg allowDamage false;
    [_bg] spawn {
        params ["_u"];
        sleep 3;
        if (!isNull _u) then { _u allowDamage true; };
    };
    [_bg, _isBgFemale, true] call LL_fnc_applyTakistaniIdentity;
    _allGuards pushBack _bg;
    sleep 0.2;
} forEach _bgSpots;

sleep 1.2;

private _hvtGrp = createGroup [east, true];
_hvtGrp setBehaviour "SAFE";
_hvtGrp setCombatMode "WHITE";
_allGroups pushBack _hvtGrp;

private _isHvtFemale = (random 1) < 0.10 && { count _fEnemyClasses > 0 };
private _hvtClass = "O_Officer_F";
if (_isHvtFemale) then {
    private _picked = selectRandom _fEnemyClasses;
    if (!isNil "_picked" && { _picked != "" }) then {
        _hvtClass = _picked;
    };
};
private _hvt = _hvtGrp createUnit [_hvtClass, _hvtPos, [], 0, "CAN_COLLIDE"];
[_hvt] joinSilent _hvtGrp;
_hvt setVariable ["not_Random", true, true];
_hvt setPosATL _hvtPos;
_hvt setDir _hvtDir;
_hvt allowDamage false;
[_hvt] spawn {
    params ["_u"];
    sleep 3;
    if (!isNull _u) then { _u allowDamage true; };
};
[_hvt, _isHvtFemale, true] call LL_fnc_applyTakistaniIdentity;
_hvt setRank "COLONEL";

missionNamespace setVariable ["LL_g_hvtAlertTriggered", false, true];
missionNamespace setVariable ["LL_g_hvtAllGuards", _allGuards];
missionNamespace setVariable ["LL_g_hvtAllGroups", _allGroups];

private _fn_triggerAlert = {
    params [["_shooter", objNull, [objNull]]];
    if (missionNamespace getVariable ["LL_g_hvtAlertTriggered", false]) exitWith {};
    missionNamespace setVariable ["LL_g_hvtAlertTriggered", true, true];

    private _guardsList = missionNamespace getVariable ["LL_g_hvtAllGuards", []];
    private _groupsList = missionNamespace getVariable ["LL_g_hvtAllGroups", []];

    {
        if (!isNull _x) then {
            _x enableAI "MOVE";
            _x enableAI "PATH";
            _x setUnitPos "AUTO";
        };
    } forEach _guardsList;

    {
        if (!isNull _x) then {
            _x setBehaviour "COMBAT";
            _x setCombatMode "RED";
            _x setSpeedMode "FULL";
        };
    } forEach _groupsList;

    if (!isNull _shooter && { side _shooter != east }) then {
        {
            if (!isNull _x) then {
                _x reveal [_shooter, 2];
            };
        } forEach _groupsList;
    };
};
missionNamespace setVariable ["LL_fnc_hvtTriggerAlert", _fn_triggerAlert];

{
    if (!isNull _x) then {
        _x addEventHandler ["FiredNear", {
            params ["_unit", "_firer", "_distance"];
            if (_distance < 250 && { !isNull _firer } && { side _firer != east }) then {
                [_firer] call (missionNamespace getVariable ["LL_fnc_hvtTriggerAlert", {}]);
            };
        }];

        _x addEventHandler ["Killed", {
            params ["_unit", "_killer", "_instigator"];
            private _src = if (!isNull _instigator) then { _instigator } else { _killer };
            [_src] call (missionNamespace getVariable ["LL_fnc_hvtTriggerAlert", {}]);
        }];

        _x addEventHandler ["Hit", {
            params ["_unit", "_causedBy", "_damage", "_instigator"];
            private _src = if (!isNull _instigator) then { _instigator } else { _causedBy };
            [_src] call (missionNamespace getVariable ["LL_fnc_hvtTriggerAlert", {}]);
        }];
    };
} forEach (_allGuards + [_hvt]);

[
    [west, independent],
    ["task_d_hvt"],
    [
        localize "STR_LL_Task_D_HVT_Desc",
        localize "STR_LL_Task_D_HVT_Title",
        localize "STR_LL_Task_D_HVT_Marker"
    ],
    [_hvt, true],
    "AUTOASSIGNED",
    5,
    true,
    "kill",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

["STR_LL_Task_D_HVT_Title", "STR_LL_Task_D_HVT_Desc"] call LL_fnc_addTaskDiary;

waitUntil {
    sleep 2;
    isNull _hvt || { !alive _hvt }
};

["task_d_hvt", "SUCCEEDED", true] call BIS_fnc_taskSetState;
missionNamespace setVariable ["LL_g_taskInProgress", false, true];

private _remainingGuards = _allGuards select { !isNull _x && { alive _x } };
if (count _remainingGuards > 0) then {
    [_remainingGuards] spawn LL_fnc_taskCleanup;
};
