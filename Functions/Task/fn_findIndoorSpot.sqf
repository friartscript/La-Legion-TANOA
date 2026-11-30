params [
    ["_rawPos", [0, 0, 0], [[]]],
    ["_building", objNull, [objNull]]
];

if (count _rawPos < 3 || { surfaceIsWater _rawPos }) exitWith {
    [_rawPos, random 360, 0, 0, false]
};

private _pos = +_rawPos;
private _rawASL = ATLToASL [_pos select 0, _pos select 1, (_pos select 2) + 0.6];
private _floorTest = lineIntersectsSurfaces [
    _rawASL,
    [_rawASL select 0, _rawASL select 1, (_rawASL select 2) - 1.2],
    objNull, objNull, true, 1, "GEOM", "NONE"
];

private _hasSolidFloor = false;
private _floorNormalZ = 1;
if (count _floorTest > 0) then {
    private _hit = _floorTest select 0;
    private _hitPosASL = _hit select 0;
    private _hitNormal = _hit select 1;
    _floorNormalZ = _hitNormal select 2;
    private _hitATL = ASLToATL _hitPosASL;
    if (_floorNormalZ >= 0.88 && { ((_hitATL select 2) - (_pos select 2)) <= 0.28 }) then {
        _hasSolidFloor = true;
        _pos set [2, (_hitATL select 2) max 0];
    } else {
        if (_floorNormalZ >= 0.88) then { _hasSolidFloor = true; };
    };
} else {
    if (((surfaceNormal _pos) select 2) >= 0.88) then {
        _hasSolidFloor = true;
    };
};

private _measureWalls = {
    params ["_candATL", "_bld"];
    private _baseZ = _candATL select 2;
    private _dirs = [0, 45, 90, 135, 180, 225, 270, 315];
    private _dists = [];
    private _sumX = 0;
    private _sumY = 0;

    {
        private _deg = _x;
        private _minD = 3.0;
        {
            private _oZ = _baseZ + _x;
            private _p1 = ATLToASL [_candATL select 0, _candATL select 1, _oZ];
            private _p2 = ATLToASL [(_candATL select 0) + (sin _deg * 3.0), (_candATL select 1) + (cos _deg * 3.0), _oZ];
            private _hits = lineIntersectsSurfaces [_p1, _p2, objNull, objNull, true, 1, "GEOM", "NONE"];
            if (count _hits > 0) then {
                private _d = _p1 vectorDistance ((_hits select 0) select 0);
                if (_d < _minD) then { _minD = _d; };
            };
        } forEach [0.55, 1.05];
        _dists pushBack _minD;
        _sumX = _sumX + (sin _deg * _minD);
        _sumY = _sumY + (cos _deg * _minD);
    } forEach _dirs;

    [_dists, _sumX, _sumY]
};

private _m1 = [_pos, _building] call _measureWalls;
_m1 params ["_dists", "_pushX", "_pushY"];

private _shiftMag = sqrt ((_pushX ^ 2) + (_pushY ^ 2));
if (_shiftMag > 0.25 && { _hasSolidFloor }) then {
    private _stepLen = (_shiftMag * 0.22) min 0.90;
    private _ux = _pushX / _shiftMag;
    private _uy = _pushY / _shiftMag;
    private _shifted = [(_pos select 0) + (_ux * _stepLen), (_pos select 1) + (_uy * _stepLen), _pos select 2];

    if (!surfaceIsWater _shifted) then {
        private _sASL = ATLToASL [_shifted select 0, _shifted select 1, (_shifted select 2) + 0.6];
        private _sFloor = lineIntersectsSurfaces [
            _sASL,
            [_sASL select 0, _sASL select 1, (_sASL select 2) - 1.1],
            objNull, objNull, true, 1, "GEOM", "NONE"
        ];
        private _sValid = false;
        if (count _sFloor > 0) then {
            private _sh = _sFloor select 0;
            private _shATL = ASLToATL (_sh select 0);
            if (((_sh select 1) select 2) >= 0.88 && { abs ((_shATL select 2) - (_pos select 2)) < 0.35 }) then {
                _shifted set [2, (_shATL select 2) max 0];
                _sValid = true;
            };
        };

        if (_sValid) then {
            private _headStart = ATLToASL [_shifted select 0, _shifted select 1, (_shifted select 2) + 0.25];
            private _headEnd = [_headStart select 0, _headStart select 1, (_headStart select 2) + 1.65];
            if (!lineIntersects [_headStart, _headEnd]) then {
                private _m2 = [_shifted, _building] call _measureWalls;
                private _d2 = _m2 select 0;
                if ((selectMin _d2) >= (selectMin _dists)) then {
                    _pos = _shifted;
                    _dists = _d2;
                };
            };
        };
    };
};

private _minClear = selectMin _dists;
private _sumClear = 0;
private _bestIdx = 0;
private _bestDirClear = -1;
{
    _sumClear = _sumClear + _x;
    if (_x > _bestDirClear) then {
        _bestDirClear = _x;
        _bestIdx = _forEachIndex;
    };
} forEach _dists;

private _avgClear = _sumClear / (count _dists max 1);
private _bestDir = _bestIdx * 45;

private _roofA = ATLToASL [_pos select 0, _pos select 1, (_pos select 2) + 1.85];
private _roofB = [_roofA select 0, _roofA select 1, (_roofA select 2) + 3.2];
private _hasRoof = lineIntersects [_roofA, _roofB];

if (!_hasSolidFloor) then { _minClear = 0; };

[_pos, _bestDir, _minClear, _avgClear, _hasRoof]
