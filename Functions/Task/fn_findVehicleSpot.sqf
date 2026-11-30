params [
    ["_center", [0, 0, 0], [[]]],
    ["_minDist", 10, [0]],
    ["_maxDist", 220, [0]],
    ["_clearance", 6.0, [0]],
    ["_avoidPositions", [], [[]]],
    ["_minAvoidDist", 16.0, [0]]
];

if (count _center < 2 || { _center isEqualTo [0, 0, 0] }) exitWith { [[0, 0, 0], random 360] };

private _solidTerrain = ["TREE", "SMALL TREE", "ROCK", "ROCKS", "BUILDING", "HOUSE", "WALL", "FENCE", "POWER LINES", "POLE", "TRANSMISSION TOWER"];
private _solidObjs = ["House", "Building", "Strategic", "NonStrategic", "Ruins", "Thing", "LandVehicle", "Air", "Ship", "AllVehicles"];

private _fnc_bestAxis = {
    params ["_p"];
    private _bestD = random 360;
    private _bestLen = -1;
    private _pASL = ATLToASL [_p select 0, _p select 1, 1.3];
    for "_deg" from 0 to 165 step 15 do {
        private _len = 0;
        {
            private _endPos = _p getPos [10, _x];
            private _endASL = ATLToASL [_endPos select 0, _endPos select 1, 1.3];
            private _hits = lineIntersectsSurfaces [_pASL, _endASL, objNull, objNull, true, 1, "GEOM", "NONE"];
            if (count _hits > 0) then {
                _len = _len + (_pASL vectorDistance ((_hits select 0) select 0));
            } else {
                _len = _len + 10;
            };
        } forEach [_deg, (_deg + 180) % 360];
        if (_len > _bestLen) then {
            _bestLen = _len;
            _bestD = _deg;
        };
    };
    _bestD
};

private _fnc_evalFootprint = {
    params ["_pt", "_dir", "_avoidList", "_avoidR", "_clr", "_tTypes", "_oTypes"];
    private _p = [_pt select 0, _pt select 1, 0];
    if (surfaceIsWater _p) exitWith { -1e9 };

    private _tooClose = false;
    {
        if (_p distance2D _x < _avoidR) exitWith { _tooClose = true; };
    } forEach _avoidList;
    if (_tooClose) exitWith { -1e9 };

    private _waterNear = false;
    {
        if (surfaceIsWater (_p getPos [10, _x])) exitWith { _waterNear = true; };
    } forEach [0, 45, 90, 135, 180, 225, 270, 315];
    if (_waterNear) exitWith { -1e9 };

    private _normZ = (surfaceNormal _p) select 2;
    if (_normZ < 0.93) exitWith { -1e9 };

    private _h0 = getTerrainHeightASL _p;
    private _maxHDiff = 0;
    {
        private _probe = _p getPos [_x select 0, (_dir + (_x select 1) + 360) % 360];
        if (surfaceIsWater _probe) exitWith { _maxHDiff = 999; };
        private _diff = abs ((getTerrainHeightASL _probe) - _h0);
        if (_diff > _maxHDiff) then { _maxHDiff = _diff; };
    } forEach [[4.8, 0], [4.8, 180], [2.4, 90], [2.4, 270]];
    if (_maxHDiff > 1.0) exitWith { -1e9 };

    private _frontPt = _p getPos [3.4, _dir];
    private _rearPt = _p getPos [3.4, (_dir + 180) % 360];

    private _overhead = false;
    {
        private _a = ATLToASL [_x select 0, _x select 1, 0.5];
        private _b = [_a select 0, _a select 1, (_a select 2) + 12];
        if (lineIntersects [_a, _b]) exitWith { _overhead = true; };
    } forEach [_p, _frontPt, _rearPt];
    if (_overhead) exitWith { -1e9 };

    private _probeR = (_clr * 0.55) max 3.0;
    private _blocked = false;
    {
        if (count (nearestTerrainObjects [_x, _tTypes, _probeR, false, true]) > 0) exitWith { _blocked = true; };
        if (count (nearestObjects [_x, _oTypes, _probeR + 1.2]) > 0) exitWith { _blocked = true; };
    } forEach [_p, _frontPt, _rearPt];
    if (_blocked) exitWith { -1e9 };

    private _boxBlocked = false;
    {
        private _aASL = ATLToASL [_p select 0, _p select 1, 1.1];
        private _endP = _p getPos [_x select 0, (_dir + (_x select 1) + 360) % 360];
        private _bASL = ATLToASL [_endP select 0, _endP select 1, 1.1];
        if (count (lineIntersectsSurfaces [_aASL, _bASL, objNull, objNull, true, 1, "GEOM", "NONE"]) > 0) exitWith {
            _boxBlocked = true;
        };
    } forEach [[5.0, 0], [5.0, 180], [2.3, 90], [2.3, 270], [4.2, 35], [4.2, 325], [4.2, 145], [4.2, 215]];
    if (_boxBlocked) exitWith { -1e9 };

    private _wideTrees = count (nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "ROCK", "ROCKS", "HOUSE", "BUILDING"], _clr + 3.5, false, true]);
    private _wideObjs = count (nearestObjects [_p, ["House", "Building"], _clr + 4.5]);
    private _score = ((_normZ - 0.90) * 600) - (_maxHDiff * 55) - (_wideTrees * 15) - (_wideObjs * 35);
    _score
};

private _bestPos = [];
private _bestDir = random 360;
private _bestScore = -1e8;

private _roads = (_center nearRoads (_maxDist min 240)) select {
    private _d = _x distance2D _center;
    _d >= _minDist && { !surfaceIsWater (getPosATL _x) }
};

if (count _roads > 0) then {
    _roads = _roads call BIS_fnc_arrayShuffle;
    private _roadLimit = (count _roads) min 32;
    for "_i" from 0 to (_roadLimit - 1) do {
        private _road = _roads select _i;
        private _rPos = getPosATL _road;
        private _conn = roadsConnectedTo _road;
        private _rDir = if (count _conn > 0) then { _rPos getDir (getPosATL (_conn select 0)) } else { [_rPos] call _fnc_bestAxis };
        private _sc = [_rPos, _rDir, _avoidPositions, _minAvoidDist, (_clearance min 6.5), _solidTerrain, _solidObjs] call _fnc_evalFootprint;
        if (_sc > -1e8) then {
            _sc = _sc + 75;
            if (_sc > _bestScore) then {
                _bestScore = _sc;
                _bestPos = _rPos;
                _bestDir = _rDir;
            };
        };
    };
};

for "_attempt" from 1 to 85 do {
    private _dist = _minDist + random ((_maxDist - _minDist) max 15);
    private _ang = random 360;
    private _cand = _center getPos [_dist, _ang];
    private _candDir = [_cand] call _fnc_bestAxis;
    private _sc = [_cand, _candDir, _avoidPositions, _minAvoidDist, _clearance, _solidTerrain, _solidObjs] call _fnc_evalFootprint;
    if (_sc > _bestScore) then {
        _bestScore = _sc;
        _bestPos = _cand;
        _bestDir = _candDir;
    };
};

if (_bestPos isEqualTo []) then {
    private _relaxedClear = (_clearance * 0.6) max 4.0;
    for "_attempt" from 1 to 60 do {
        private _dist = (_minDist min 12) + random ((_maxDist - (_minDist min 12)) max 20);
        private _ang = random 360;
        private _cand = _center getPos [_dist, _ang];
        private _candDir = [_cand] call _fnc_bestAxis;
        private _sc = [_cand, _candDir, _avoidPositions, _minAvoidDist * 0.75, _relaxedClear, ["TREE", "ROCK", "ROCKS", "BUILDING", "HOUSE", "WALL"], _solidObjs] call _fnc_evalFootprint;
        if (_sc > _bestScore) then {
            _bestScore = _sc;
            _bestPos = _cand;
            _bestDir = _candDir;
        };
    };
};

if (_bestPos isEqualTo []) then {
    private _fb = _center findEmptyPosition [8, _maxDist, "O_Truck_02_fuel_F"];
    if (count _fb >= 2 && { !surfaceIsWater _fb }) then {
        _bestPos = _fb;
    } else {
        _bestPos = [_center, 15, 90, -1, 360, 4.5, 0.90] call LL_fnc_findSafeLandPos;
    };
    _bestDir = [_bestPos] call _fnc_bestAxis;
};

_bestPos set [2, 0];
[_bestPos, _bestDir]
