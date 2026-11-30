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

if (count _validSpawnPoints < 2) then {
    while { count _validSpawnPoints < 2 } do {
        private _fbPos = [_centerPos, 40, (_radius min 160), -1, 360, 2.5, 0.90] call LL_fnc_findSafeLandPos;
        private _dummyLogic = "Logic" createVehicleLocal _fbPos;
        _validSpawnPoints pushBack _dummyLogic;
    };
};

private _numSpawns = (1 + floor (random 2)) min (count _validSpawnPoints);
private _shuffled = _validSpawnPoints call BIS_fnc_arrayShuffle;
private _selectedLogics = _shuffled select [0, _numSpawns];

private _sitePrimary = missionNamespace getVariable [format ["LL_g_sitePrimaryPos_%1", _locMarker], []];
if (count _sitePrimary == 3) then {
    private _pLogicMatches = _validSpawnPoints select { (getPosATL _x) distance2D _sitePrimary < 2 };
    if (count _pLogicMatches > 0) then {
        private _pLogic = _pLogicMatches select 0;
        _selectedLogics = [_pLogic] + ((_validSpawnPoints - [_pLogic]) select [0, _numSpawns - 1]);
    };
};

{
    _x setVariable ["LL_logic_occupied", true];
    private _p = getPosATL _x;
    if (_p isEqualTo [0, 0, 0]) then { _p = getPos _x; };
    _usedPositions pushBack _p;
} forEach _selectedLogics;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

missionNamespace setVariable ["LL_TaskD_Doc_NumZones", _numSpawns, true];
private _targetIndex = floor random _numSpawns;
missionNamespace setVariable ["LL_TaskD_Doc_AllUnits", [], true];
private _targetOfficer = objNull;

for "_i" from 0 to (_numSpawns - 1) do {
    private _logic = _selectedLogics select _i;
    private _spawnPos = getPosATL _logic;
    if (_spawnPos isEqualTo [0, 0, 0]) then { _spawnPos = getPos _logic; };
    private _spawnDir = _logic getVariable ["LL_spot_dir", getDir _logic];

    private _nearBldgDoc = nearestBuilding _spawnPos;
    private _isIndoorOfficer = false;
    if (!isNull _nearBldgDoc && { _spawnPos distance2D _nearBldgDoc < 35 }) then {
        private _cfgDoc = configFile >> "CfgVehicles" >> (typeOf _nearBldgDoc);
        private _doorsDoc = if (isClass _cfgDoc) then { getNumber (_cfgDoc >> "numberOfDoors") } else { 0 };
        private _refDoc = [_spawnPos, _nearBldgDoc] call LL_fnc_findIndoorSpot;
        _refDoc params ["_refPos", "_openDir", "_minClr", "_avgClr", "_hasRoof"];

        private _isSealedDoc = (_minClr < 0.45);
        if (!_isSealedDoc && { _doorsDoc == 0 }) then {
            private _hasExitDoc = false;
            private _spASLDoc = ATLToASL [_refPos select 0, _refPos select 1, (_refPos select 2) + 1.0];
            for "_deg" from 0 to 315 step 45 do {
                private _outASLDoc = ATLToASL [
                    (_refPos select 0) + (sin _deg * 8),
                    (_refPos select 1) + (cos _deg * 8),
                    (_refPos select 2) + 1.0
                ];
                if (!lineIntersects [_spASLDoc, _outASLDoc]) exitWith { _hasExitDoc = true; };
            };
            _isSealedDoc = !_hasExitDoc;
        };

        if (_isSealedDoc) then {
            _spawnPos = [_centerPos, 15, 70, -1, 360, 2.5, 0.90] call LL_fnc_findSafeLandPos;
            _spawnPos set [2, 0.05];
        } else {
            _spawnPos = _refPos;
            _spawnDir = _openDir;
            _isIndoorOfficer = _hasRoof;
        };

        if (_doorsDoc > 0) then {
            for "_d" from 1 to _doorsDoc do {
                _nearBldgDoc setVariable [format ["bis_disabled_Door_%1", _d], 0, true];
            };
        };
    } else {
        _spawnPos set [2, 0.05];
    };

    private _patrolConfigs = [
        [3, 18, 45, 0, "SAFE"],
        [3, 50, 95, 120, "SAFE"],
        [3, 100, 175, 240, "AWARE"]
    ];
    private _patrolRes = [_spawnPos, _patrolConfigs, "YELLOW", 0.15, ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F"], true] call LL_fnc_spawnEnemyPatrols;
    private _zoneGuards = _patrolRes select 0;

    sleep 0.8;

    private _grpOfficer = createGroup [east, true];
    _grpOfficer setBehaviour "SAFE";
    _grpOfficer setCombatMode "YELLOW";
    private _fEnemyClasses = (missionNamespace getVariable ["MISSION_EnemyClasses_Female", []]) select { isClass (configFile >> "CfgVehicles" >> _x) };
    private _isOfficerFemale = (random 1) < 0.10 && { count _fEnemyClasses > 0 };
    private _officerClass = "O_Officer_F";
    if (_isOfficerFemale) then {
        private _picked = selectRandom _fEnemyClasses;
        if (!isNil "_picked" && { _picked != "" }) then {
            _officerClass = _picked;
        };
    };
    private _officer = _grpOfficer createUnit [_officerClass, _spawnPos, [], 0, "CAN_COLLIDE"];
    [_officer] joinSilent _grpOfficer;
    _officer setVariable ["not_Random", true, true];
    _officer setPosATL _spawnPos;
    _officer setDir _spawnDir;
    _officer allowDamage false;
    [_officer] spawn {
        params ["_u"];
        sleep 3;
        if (!isNull _u) then { _u allowDamage true; };
    };
    [_officer, _isOfficerFemale, true] call LL_fnc_applyTakistaniIdentity;
    _officer setRank "COLONEL";

    if (_isIndoorOfficer && { !isNull _nearBldgDoc }) then {
        private _bPosAll = _nearBldgDoc buildingPos -1;
        if (count _bPosAll >= 2) then {
            private _indoorWps = [_spawnPos];
            {
                if (_x distance2D _spawnPos >= 2.5 && { count _indoorWps < 3 }) then {
                    private _cRef = [_x, _nearBldgDoc] call LL_fnc_findIndoorSpot;
                    if ((_cRef select 2) >= 0.45) then {
                        _indoorWps pushBack (_cRef select 0);
                    };
                };
            } forEach (_bPosAll call BIS_fnc_arrayShuffle);
            if (count _indoorWps >= 2) then {
                {
                    private _wpO = _grpOfficer addWaypoint [_x, 0];
                    _wpO setWaypointType "MOVE";
                    _wpO setWaypointSpeed "LIMITED";
                    _wpO setWaypointBehaviour "SAFE";
                    _wpO setWaypointTimeout [6, 12, 22];
                } forEach _indoorWps;
                private _wpOC = _grpOfficer addWaypoint [_indoorWps select 0, 0];
                _wpOC setWaypointType "CYCLE";
            } else {
                _officer disableAI "PATH";
            };
        } else {
            _officer disableAI "PATH";
        };
    } else {
        private _offWp1 = [_spawnPos, 6, 18, random 360, 140, 2.0, 0.88] call LL_fnc_findSafeLandPos;
        private _offWp2 = [_spawnPos, 6, 18, random 360, 140, 2.0, 0.88] call LL_fnc_findSafeLandPos;
        {
            private _wpO = _grpOfficer addWaypoint [_x, 0];
            _wpO setWaypointType "MOVE";
            _wpO setWaypointSpeed "LIMITED";
            _wpO setWaypointBehaviour "SAFE";
            _wpO setWaypointTimeout [5, 10, 18];
        } forEach [_offWp1, _offWp2];
        private _wpOC = _grpOfficer addWaypoint [_offWp1, 0];
        _wpOC setWaypointType "CYCLE";
    };

    private _allUnits = missionNamespace getVariable ["LL_TaskD_Doc_AllUnits", []];
    _allUnits append _zoneGuards;
    _allUnits pushBack _officer;
    missionNamespace setVariable ["LL_TaskD_Doc_AllUnits", _allUnits, true];

    if (_i == _targetIndex) then {
        _officer setVariable ["LL_hasDocuments", true, true];
        _targetOfficer = _officer;
    } else {
        _officer setVariable ["LL_hasDocuments", false, true];
    };

    _officer addEventHandler ["Killed", {
        params ["_unit"];

        if (_unit getVariable ["LL_hasDocuments", false]) then {
            if (isNil "LL_fnc_taskD_docComplete") then {
                missionNamespace setVariable ["LL_fnc_taskD_docComplete", {
                    params ["_unit"];
                    ["task_d_documents", "SUCCEEDED", true] call BIS_fnc_taskSetState;
                    missionNamespace setVariable ["LL_g_taskInProgress", false, true];

                    private _allU = missionNamespace getVariable ["LL_TaskD_Doc_AllUnits", []];
                    private _alive = _allU select { alive _x };
                    if (count _alive > 0) then {
                        [_alive] spawn LL_fnc_taskCleanup;
                    };
                }];
            };

            [
                _unit,
                format ["<t color='#FFFF00'>%1</t>", localize "STR_LL_Task_01_Action"],
                {
                    params ["_target", "_caller"];
                    [_caller] remoteExecCall ["LL_fnc_taskDocumentReward", _caller];
                    [_target] call (missionNamespace getVariable "LL_fnc_taskD_docComplete");
                },
                3, true
            ] call LL_fnc_taskActionRegister;

            private _alivePlayers = allPlayers select { alive _x };
            private _allTaskUnits = missionNamespace getVariable ["LL_TaskD_Doc_AllUnits", []];
            private _guards = _allTaskUnits select { alive _x && { _x != _unit } };
            if (count _guards > 0 && { count _alivePlayers > 0 }) then {
                private _grpsProcessed = [];
                {
                    private _guard = _x;
                    _guard enableAI "PATH";
                    _guard setBehaviour "COMBAT";
                    _guard setCombatMode "RED";
                    _guard setSpeedMode "FULL";
                    { _guard reveal [_x, 4]; } forEach _alivePlayers;

                    private _grp = group _guard;
                    if !(_grp in _grpsProcessed) then {
                        _grpsProcessed pushBack _grp;
                        private _refPos = getPosATL (leader _grp);
                        private _sortedPlayers = [_alivePlayers, [], { _x distance2D _refPos }, "ASCEND"] call BIS_fnc_sortBy;
                        private _nearest = _sortedPlayers select 0;
                        while { count waypoints _grp > 0 } do { deleteWaypoint [_grp, 0]; };
                        private _wp = _grp addWaypoint [getPosATL _nearest, 10];
                        _wp setWaypointType "SAD";
                    };
                } forEach _guards;
            };
        };
    }];
};

[
    [west, independent],
    ["task_d_documents"],
    [
        localize "STR_LL_Task_01_Desc",
        localize "STR_LL_Task_01_Title",
        localize "STR_LL_Task_01_Marker"
    ],
    [_targetOfficer, true],
    "AUTOASSIGNED",
    5,
    true,
    "documents",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

["STR_LL_Diary_Task01_Title", "STR_LL_Diary_Task01_Text"] call LL_fnc_addTaskDiary;
