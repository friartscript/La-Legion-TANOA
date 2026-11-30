params [
    ["_center", [0, 0, 0], [[]]],
    ["_minDist", 5, [0]],
    ["_maxDist", 40, [0]],
    ["_prefDir", -1, [0]],
    ["_dirArc", 360, [0]],
    ["_clearance", 2.0, [0]],
    ["_maxSlope", 0.88, [0]]
];

if (count _center < 2 || { _center isEqualTo [0, 0, 0] }) exitWith { [0, 0, 0] };

private _terrainTypes = ["TREE", "SMALL TREE", "ROCK", "ROCKS", "BUILDING", "HOUSE", "WALL", "FENCE"];
private _objTypes = ["House", "Building", "Strategic", "Wall", "AllVehicles"];
private _span = (_maxDist - _minDist) max 5;
private _res = [];

for "_attempt" from 1 to 32 do {
    private _d = if (_prefDir >= 0) then {
        (_prefDir - (_dirArc / 2) + random _dirArc + 360) % 360
    } else {
        random 360
    };
    private _dist = _minDist + random _span;
    private _test = _center getPos [_dist, _d];
    if (
        !surfaceIsWater _test &&
        { ((surfaceNormal _test) select 2) >= _maxSlope } &&
        { count (nearestTerrainObjects [_test, _terrainTypes, _clearance, false, true]) == 0 } &&
        { count (nearestObjects [_test, _objTypes, _clearance]) == 0 }
    ) exitWith {
        _test set [2, 0];
        _res = _test;
    };
};

if (_res isEqualTo []) then {
    for "_attempt" from 1 to 20 do {
        private _d = random 360;
        private _dist = _minDist + random _span;
        private _test = _center getPos [_dist, _d];
        if (!surfaceIsWater _test && { ((surfaceNormal _test) select 2) >= 0.80 }) exitWith {
            _test set [2, 0];
            _res = _test;
        };
    };
};

if (_res isEqualTo []) then {
    for "_r" from (_minDist max 10) to 5 step -10 do {
        for "_stepD" from 0 to 315 step 45 do {
            private _tp = _center getPos [_r, _stepD];
            if (!surfaceIsWater _tp) exitWith { _res = _tp; };
        };
        if !(_res isEqualTo []) exitWith {};
    };
};

if (_res isEqualTo []) then { _res = +_center; };
_res set [2, 0];
_res
