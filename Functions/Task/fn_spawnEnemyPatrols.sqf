params [
    ["_anchorPos", [0, 0, 0], [[]]],
    ["_patrolConfigs", [], [[]]],
    ["_combatMode", "YELLOW", [""]],
    ["_femaleChance", 0.15, [0]],
    ["_unitClasses", ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F", "O_G_Soldier_LAT_F"], [[]]],
    ["_allowRoadPatrol", true, [true]]
];

if (count _anchorPos < 2 || { _anchorPos isEqualTo [0, 0, 0] } || { count _patrolConfigs == 0 }) exitWith {
    [[], []]
};

private _allGuards = [];
private _allGroups = [];
private _globalRotation = random 360;
private _fEnemyClasses = (missionNamespace getVariable ["MISSION_EnemyClasses_Female", []]) select { isClass (configFile >> "CfgVehicles" >> _x) };
private _validClasses = _unitClasses select { isClass (configFile >> "CfgVehicles" >> _x) };
if (count _validClasses == 0) then { _validClasses = ["O_G_Soldier_F"]; };

private _formations = ["STAG COLUMN", "COLUMN", "WEDGE", "LINE"];
private _localRoads = if (_allowRoadPatrol) then {
    (_anchorPos nearRoads 220) select { !surfaceIsWater (getPosATL _x) }
} else {
    []
};
private _roadPatrolUsed = false;

{
    _x params ["_sz", "_minD", "_maxD", "_baseDir", "_behav"];

    private _dirJitter = (_baseDir + _globalRotation + (-28 + random 56) + 360) % 360;
    private _grpCenter = [_anchorPos, _minD, _maxD, _dirJitter, 85, 2.5, 0.88] call LL_fnc_findSafeLandPos;

    private _grp = createGroup [east, true];
    _grp setBehaviour _behav;
    _grp setSpeedMode "LIMITED";
    _grp setCombatMode _combatMode;

    for "_g" from 1 to _sz do {
        private _isFemale = (random 1) < _femaleChance && { count _fEnemyClasses > 0 };
        private _guardClass = selectRandom _validClasses;
        if (_isFemale) then {
            private _picked = selectRandom _fEnemyClasses;
            if (!isNil "_picked" && { _picked != "" }) then {
                _guardClass = _picked;
            };
        };

        private _guardSpot = [_grpCenter, 2, 7, -1, 360, 1.5, 0.85] call LL_fnc_findSafeLandPos;
        _guardSpot set [2, 0.1];

        private _guard = _grp createUnit [_guardClass, _guardSpot, [], 0, "CAN_COLLIDE"];
        if (!isNull _guard) then {
            [_guard] joinSilent _grp;
            _guard setVariable ["not_Random", true, true];
            _guard setPosATL _guardSpot;
            _guard setDir (random 360);
            _guard allowDamage false;
            _guard setDamage 0;
            _guard setBleedingRemaining 0;
            [_guard] spawn {
                params ["_u"];
                sleep 3;
                if (!isNull _u) then {
                    _u setDamage 0;
                    _u setBleedingRemaining 0;
                    _u allowDamage true;
                };
            };
            [_guard, _isFemale, true] call LL_fnc_applyTakistaniIdentity;
            _guard setSkill ["courage", 0.95 + random 0.05];
            _guard allowFleeing 0;
            _allGuards pushBack _guard;
        };
        sleep 0.15;
    };

    private _waypointsPos = [];
    private _useRoad = (!_roadPatrolUsed) && { count _localRoads >= 4 } && { _minD >= 35 } && { random 1 < 0.65 };

    if (_useRoad) then {
        _roadPatrolUsed = true;
        private _curRoad = selectRandom _localRoads;
        private _visited = [_curRoad];
        _waypointsPos pushBack (getPosATL _curRoad);
        for "_step" from 1 to 4 do {
            private _conn = (roadsConnectedTo _curRoad) select { !(_x in _visited) && { !surfaceIsWater (getPosATL _x) } };
            if (count _conn == 0) exitWith {};
            private _nextR = selectRandom _conn;
            for "_hop" from 1 to 2 do {
                private _nextConn = (roadsConnectedTo _nextR) select { !(_x in _visited) && { !surfaceIsWater (getPosATL _x) } };
                if (count _nextConn > 0) then {
                    _visited pushBack _nextR;
                    _nextR = selectRandom _nextConn;
                };
            };
            _visited pushBack _nextR;
            _curRoad = _nextR;
            _waypointsPos pushBack (getPosATL _curRoad);
        };
    };

    if (count _waypointsPos < 3) then {
        _waypointsPos = [];
        private _pattern = floor random 3;
        private _wpCount = 4 + floor random 3;
        private _spin = selectRandom [-1, 1];
        private _startAng = random 360;

        switch (_pattern) do {
            case 0: {
                private _loopCenter = if (_minD <= 30) then { _anchorPos } else { _grpCenter };
                private _loopRMin = if (_minD <= 30) then { (_minD max 12) } else { 18 };
                private _loopRMax = if (_minD <= 30) then { (_maxD min 42) } else { 48 };
                private _stepAng = 360 / _wpCount;
                for "_w" from 0 to (_wpCount - 1) do {
                    private _a = (_startAng + (_spin * _w * _stepAng) + (-20 + random 40) + 360) % 360;
                    _waypointsPos pushBack ([_loopCenter, _loopRMin, _loopRMax, _a, 35, 2.0, 0.85] call LL_fnc_findSafeLandPos);
                };
            };
            case 1: {
                for "_w" from 1 to _wpCount do {
                    private _a = random 360;
                    private _r1 = 12 + random 15;
                    private _r2 = _r1 + 18 + random 25;
                    _waypointsPos pushBack ([_grpCenter, _r1, _r2, _a, 60, 2.0, 0.85] call LL_fnc_findSafeLandPos);
                };
            };
            default {
                private _axisDir = (_dirJitter + selectRandom [75, 90, 105, 270]) % 360;
                private _pA = [_grpCenter, 18, 45, _axisDir, 40, 2.0, 0.85] call LL_fnc_findSafeLandPos;
                private _pB = [_grpCenter, 8, 22, (_axisDir + 90) % 360, 45, 2.0, 0.85] call LL_fnc_findSafeLandPos;
                private _pC = [_grpCenter, 18, 45, (_axisDir + 180) % 360, 40, 2.0, 0.85] call LL_fnc_findSafeLandPos;
                private _pD = [_grpCenter, 8, 22, (_axisDir + 270) % 360, 45, 2.0, 0.85] call LL_fnc_findSafeLandPos;
                _waypointsPos = if (_spin > 0) then { [_pA, _pB, _pC, _pD] } else { [_pD, _pC, _pB, _pA] };
            };
        };
    };

    private _chosenForm = selectRandom _formations;
    {
        private _wp = _grp addWaypoint [_x, 3];
        _wp setWaypointType "MOVE";
        _wp setWaypointSpeed "LIMITED";
        _wp setWaypointTimeout [3, 7 + random 4, 14 + random 8];
        if (_forEachIndex == 0) then {
            _wp setWaypointFormation _chosenForm;
            _wp setWaypointBehaviour _behav;
            _wp setWaypointCombatMode _combatMode;
        };
    } forEach _waypointsPos;

    private _wpCycle = _grp addWaypoint [_waypointsPos select 0, 3];
    _wpCycle setWaypointType "CYCLE";

    _allGroups pushBack _grp;
    sleep 0.35;
} forEach _patrolConfigs;

[_allGuards, _allGroups]
