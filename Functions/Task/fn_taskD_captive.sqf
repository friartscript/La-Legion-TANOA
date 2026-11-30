if (!isServer) exitWith {};

params [
    ["_locMarker", "", [""]]
];

if (_locMarker == "" || { !(_locMarker in allMapMarkers) }) exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
};

private _centerPos = getMarkerPos _locMarker;
if (_centerPos isEqualTo [0, 0, 0]) exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
};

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

private _spawnPos = +_centerPos;
private _spawnDir = random 360;
private _chosenLogic = objNull;
private _sitePrimary = missionNamespace getVariable [format ["LL_g_sitePrimaryPos_%1", _locMarker], []];

if (count _sitePrimary == 3) then {
    _spawnPos = +_sitePrimary;
    private _primaryMatches = _validSpawnPoints select { (getPosATL _x) distance2D _sitePrimary < 2 };
    if (count _primaryMatches > 0) then {
        _chosenLogic = _primaryMatches select 0;
        _chosenLogic setVariable ["LL_logic_occupied", true];
        _spawnDir = _chosenLogic getVariable ["LL_spot_dir", getDir _chosenLogic];
    };
} else {
    if (count _validSpawnPoints > 0) then {
        private _shuffled = _validSpawnPoints call BIS_fnc_arrayShuffle;
        _chosenLogic = _shuffled select 0;
        _chosenLogic setVariable ["LL_logic_occupied", true];
        _spawnPos = getPosATL _chosenLogic;
        _spawnDir = _chosenLogic getVariable ["LL_spot_dir", getDir _chosenLogic];
    } else {
        _spawnPos = [_centerPos, 40, (_radius min 120), -1, 360, 3.0, 0.90] call LL_fnc_findSafeLandPos;
    };
};

private _nearBldg = nearestBuilding _spawnPos;
if (!isNull _nearBldg && { _spawnPos distance2D _nearBldg < 35 }) then {
    private _cfg = configFile >> "CfgVehicles" >> (typeOf _nearBldg);
    private _numDoors = if (isClass _cfg) then { getNumber (_cfg >> "numberOfDoors") } else { 0 };
    private _refined = [_spawnPos, _nearBldg] call LL_fnc_findIndoorSpot;
    _refined params ["_refPos", "_openDir", "_minClr"];

    private _isBlocked = (_minClr < 0.55);
    if (!_isBlocked && { _numDoors == 0 }) then {
        private _hasExit = false;
        private _spASL = ATLToASL [_refPos select 0, _refPos select 1, (_refPos select 2) + 1.0];
        for "_deg" from 0 to 315 step 45 do {
            private _outASL = ATLToASL [
                (_refPos select 0) + (sin _deg * 8),
                (_refPos select 1) + (cos _deg * 8),
                (_refPos select 2) + 1.0
            ];
            if (!lineIntersects [_spASL, _outASL]) exitWith { _hasExit = true; };
        };
        _isBlocked = !_hasExit;
    };

    if (_isBlocked) then {
        private _alternativePoint = objNull;
        private _altRef = [];
        {
            private _candPos = getPosATL _x;
            private _candBldg = nearestBuilding _candPos;
            private _candDoors = if (!isNull _candBldg) then { getNumber (configFile >> "CfgVehicles" >> (typeOf _candBldg) >> "numberOfDoors") } else { 0 };
            if (_candDoors > 0) then {
                private _candRef = [_candPos, _candBldg] call LL_fnc_findIndoorSpot;
                if ((_candRef select 2) >= 0.55) exitWith {
                    _alternativePoint = _x;
                    _altRef = _candRef;
                };
            };
        } forEach _validSpawnPoints;

        if (!isNull _alternativePoint) then {
            _alternativePoint setVariable ["LL_logic_occupied", true];
            _spawnPos = _altRef select 0;
            _spawnDir = _altRef select 1;
            _nearBldg = nearestBuilding _spawnPos;
            _numDoors = if (!isNull _nearBldg) then { getNumber (configFile >> "CfgVehicles" >> (typeOf _nearBldg) >> "numberOfDoors") } else { 0 };
        } else {
            _spawnPos = [_centerPos, 15, 70, -1, 360, 3.0, 0.90] call LL_fnc_findSafeLandPos;
            _spawnPos set [2, 0.05];
        };
    } else {
        _spawnPos = _refPos;
        _spawnDir = _openDir;
    };

    if (!isNull _nearBldg && { _numDoors > 0 }) then {
        for "_d" from 1 to _numDoors do {
            _nearBldg setVariable [format ["bis_disabled_Door_%1", _d], 0, true];
        };
    };
} else {
    _spawnPos set [2, 0.05];
};

if ((_spawnPos select 2) < 0) then { _spawnPos set [2, 0.05]; };
_usedPositions pushBack _spawnPos;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

private _captivePatrolConfigs = [
    [2, 10, 24, 0, "SAFE"],
    [3, 32, 68, 120, "SAFE"],
    [3, 80, 155, 240, "AWARE"]
];

private _patrolRes = [_spawnPos, _captivePatrolConfigs, "RED", 0.20, ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F"], true] call LL_fnc_spawnEnemyPatrols;
private _allUnits = _patrolRes select 0;

sleep 1.2;

private _grpCiv = createGroup [civilian, true];
private _fClasses = (missionNamespace getVariable ["MISSION_CivilianClasses_Female", []]) select { isClass (configFile >> "CfgVehicles" >> _x) && _x != "C_man_1" };
private _mClasses = (missionNamespace getVariable ["MISSION_CivilianClasses_Male", ["C_Man_casual_1_F_tanoan", "C_man_1"]]) select { isClass (configFile >> "CfgVehicles" >> _x) };
if (count _mClasses == 0) then { _mClasses = ["C_man_1"]; };
private _isHostageFemale = (random 1) < 0.35 && { count _fClasses > 0 };
private _hostageClass = if (_isHostageFemale) then {
    selectRandom _fClasses
} else {
    selectRandom _mClasses
};
private _hostage = _grpCiv createUnit [_hostageClass, _spawnPos, [], 0, "CAN_COLLIDE"];
_hostage setVariable ["not_Random", true, true];
_hostage setPosATL _spawnPos;
_hostage setDir _spawnDir;
_hostage allowDamage false;
_hostage setDamage 0;
_hostage setBleedingRemaining 0;
[_hostage] spawn {
    params ["_u"];
    sleep 3;
    if (!isNull _u) then {
        _u setDamage 0;
        _u setBleedingRemaining 0;
        _u allowDamage true;
    };
};
[_hostage, _isHostageFemale, false] call LL_fnc_applyTakistaniIdentity;

_hostage setCaptive true;
removeAllWeapons _hostage;
removeBackpack _hostage;

_hostage setVariable ["LL_Task_Status", "WAIT"];

_hostage disableAI "MOVE";
_hostage disableAI "ANIM";
_hostage setUnitPos "UP";
_hostage switchMove "Acts_ExecutionVictim_Loop";
_hostage setDamage 0;
_hostage setBleedingRemaining 0;

_hostage addEventHandler ["AnimDone", {
    params ["_unit"];
    if (alive _unit && { (_unit getVariable ["LL_Task_Status", "WAIT"]) == "WAIT" }) then {
        _unit switchMove "Acts_ExecutionVictim_Loop";
    };
}];

_hostage addEventHandler ["Killed", {
    ["task_d_captive", "FAILED", true] call BIS_fnc_taskSetState;
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
}];

[
    _hostage,
    format ["<t color='#FFFF00'>%1</t>", localize "STR_LL_Task_00_Action"],
    {
        params ["_target", "_caller"];
        _target setVariable ["LL_Task_Status", "ACTION"];

        [_target, _caller] spawn {
            params ["_hostage", "_caller"];

            _hostage setCaptive false;
            _hostage enableAI "ANIM";

            private _hostageFixedPos = getPosATL _hostage;
            private _hostageFixedDir = getDir _hostage;

            _hostage switchMove "Acts_ExecutionVictim_Unbow";

            private _tStart = time;
            while { alive _hostage && { (_hostage getVariable ["LL_Task_Status", "WAIT"]) == "ACTION" } && { (time - _tStart) < 8.5 } } do {
                _hostage setPosATL _hostageFixedPos;
                _hostage setDir _hostageFixedDir;
                sleep 0.05;
            };

            if (!alive _hostage) exitWith {};

            _hostage setPosATL _hostageFixedPos;
            _hostage setDir _hostageFixedDir;
            _hostage switchMove "";
            _hostage setVariable ["LL_Task_Status", "FREE"];

            { _hostage enableAI _x; } forEach ["MOVE", "AUTOTARGET", "TARGET"];
            _hostage setUnitPos "UP";
            _hostage setSkill ["courage", 1];
            _hostage allowFleeing 0;
            _hostage disableAI "FSM";
            _hostage disableAI "AUTOCOMBAT";
            _hostage disableAI "SUPPRESSION";
            _hostage setBehaviour "CARELESS";
            _hostage setSpeedMode "FULL";

            [_hostage] joinSilent (group _caller);

            [_hostage, _caller] spawn {
                params ["_h", "_rescuer"];
                while { alive _h && { alive _rescuer } && { group _h == group _rescuer } } do {
                    if (vehicle _h == _h && { _h distance2D _rescuer > 30 }) then {
                        [_h, getPosATL _rescuer] remoteExecCall ["doMove", _h];
                    };
                    sleep 5;
                };
            };

            ["task_d_captive", "SUCCEEDED", true] call BIS_fnc_taskSetState;
            missionNamespace setVariable ["LL_g_taskInProgress", false, true];
        };
    },
    4, false, false
] call LL_fnc_taskActionRegister;

[
    [west, independent],
    ["task_d_captive"],
    [
        localize "STR_LL_Task_00_Desc",
        localize "STR_LL_Task_00_Title",
        localize "STR_LL_Task_00_MarkerMain"
    ],
    [_hostage, true],
    "AUTOASSIGNED",
    5,
    true,
    "interact",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

["STR_LL_Diary_Task00_Title", "STR_LL_Diary_Task00_Text"] call LL_fnc_addTaskDiary;

waitUntil {
    sleep 2;
    isNull _hostage || { !alive _hostage } || { (_hostage getVariable ["LL_Task_Status", "WAIT"]) == "FREE" }
};

private _guards = _allUnits select { alive _x };
if (count _guards > 0) then {
    [_guards] spawn LL_fnc_taskCleanup;
};
