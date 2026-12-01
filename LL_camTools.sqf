LL_fnc_safeCamPos = {
    params ["_wantASL", "_tgtASL", ["_ignore", []], ["_minH", 1.5]];

    private _ig1 = if (count _ignore > 0) then { _ignore select 0 } else { objNull };
    private _ig2 = if (count _ignore > 1) then { _ignore select 1 } else { objNull };
    private _pos = +_wantASL;

    private _floorZ = ((getTerrainHeightASL _pos) max 0) + _minH;
    if ((_pos select 2) < _floorZ) then { _pos set [2, _floorZ]; };

    private _down = lineIntersectsSurfaces [
        _pos vectorAdd [0, 0, 0.6], _pos vectorAdd [0, 0, -_minH],
        _ig1, _ig2, true, 1, "GEOM", "NONE"
    ];
    if (count _down > 0) then {
        private _hitZ = (((_down select 0) select 0) select 2);
        _pos set [2, _hitZ + _minH];
    };

    private _tgtTop = _tgtASL vectorAdd [0, 0, 0.5];
    private _fnBlocked = {
        (terrainIntersectASL [_tgtTop, _this]) ||
        { count lineIntersectsSurfaces [_tgtTop, _this, _ig1, _ig2, true, 1, "VIEW", "NONE"] > 0 }
    };

    if (_pos call _fnBlocked) then {
        private _hit = lineIntersectsSurfaces [_tgtTop, _pos, _ig1, _ig2, true, 1, "VIEW", "NONE"];
        private _dir = _tgtTop vectorFromTo _pos;
        private _dist = _tgtTop vectorDistance _pos;
        if (count _hit > 0) then {
            _dist = (_tgtTop vectorDistance ((_hit select 0) select 0)) - 1.5;
        };
        if (_dist >= 6) then {
            _pos = _tgtTop vectorAdd (_dir vectorMultiply _dist);
        } else {
            for "_i" from 1 to 6 do {
                if !(_pos call _fnBlocked) exitWith {};
                _pos = _pos vectorAdd [0, 0, 4];
            };
        };
    };

    _pos
};

LL_fnc_camReset = {
    missionNamespace setVariable ["LL_cam_lastPos", []];
    missionNamespace setVariable ["LL_cam_lastTarget", []];
    missionNamespace setVariable ["LL_cam_lastT", diag_tickTime];
};

LL_fnc_camApply = {
    params ["_cam", "_wantASL", "_tgtASL", "_fov", ["_rate", 6]];

    private _now = diag_tickTime;
    private _lastT = missionNamespace getVariable ["LL_cam_lastT", _now];
    private _dt = ((_now - _lastT) max 0) min 0.1;
    missionNamespace setVariable ["LL_cam_lastT", _now];

    private _lastPos = missionNamespace getVariable ["LL_cam_lastPos", []];
    private _lastTarget = missionNamespace getVariable ["LL_cam_lastTarget", []];
    private _pos = +_wantASL;
    private _target = +_tgtASL;
    if (count _lastPos == 3 && {count _lastTarget == 3}) then {
        private _blend = 1 - exp (-_rate * _dt);
        _pos = _lastPos vectorAdd ((_wantASL vectorDiff _lastPos) vectorMultiply _blend);
        _target = _lastTarget vectorAdd ((_tgtASL vectorDiff _lastTarget) vectorMultiply _blend);
    };
    missionNamespace setVariable ["LL_cam_lastPos", _pos];
    missionNamespace setVariable ["LL_cam_lastTarget", _target];

    _cam camSetPos (ASLToAGL _pos);
    _cam camSetTarget (ASLToAGL _target);
    _cam camSetFov _fov;
    _cam camCommit 0;
};

LL_fnc_findOpenCamSpot = {
    params ["_center", "_rMin", "_rMax", "_lookAtASL", ["_h", 1.2], ["_prefDir", -1], ["_spread", 360]];

    private _best = [];
    private _bestScore = -1e6;
    private _types = ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "BUILDING", "HOUSE", "WALL", "FENCE"];

    for "_i" from 1 to 60 do {
        private _dir = if (_prefDir < 0) then { random 360 } else { (_prefDir + (random _spread) - (_spread / 2) + 360) % 360 };
        private _p = _center getPos [_rMin + random (_rMax - _rMin), _dir];
        if (!surfaceIsWater _p) then {
            private _asl = [_p select 0, _p select 1, (getTerrainHeightASL _p) + _h];
            private _obst = count nearestTerrainObjects [_p, _types, 6, false, true];
            private _veh = count nearestObjects [_p, ["AllVehicles"], 6];
            private _flat = (surfaceNormal _p) select 2;
            private _los = !(terrainIntersectASL [_asl, _lookAtASL]) &&
                            { count lineIntersectsSurfaces [_asl, _lookAtASL, objNull, objNull, true, 1, "VIEW", "NONE"] == 0 };
            private _score = (if (_los) then { 100 } else { 0 }) - (_obst * 10) - (_veh * 40) + (_flat * 20);
            if (_score > _bestScore) then { _bestScore = _score; _best = _asl; };
        };
    };
    _best
};

LL_fnc_camGroundSpot = {
    params ["_center", "_rMin", "_rMax", "_lookAtASL", "_h", "_prefDir", "_spread"];

    private _spot = [_center, _rMin, _rMax, _lookAtASL, _h, _prefDir, _spread] call LL_fnc_findOpenCamSpot;
    if (_spot isEqualTo []) then {
        private _fb = _center getPos [(_rMin + _rMax) / 2, _prefDir];
        _spot = [_fb select 0, _fb select 1, (getTerrainHeightASL _fb) + _h];
    };
    _spot
};

LL_fnc_camSnap = {
    params ["_cam", "_posASL", "_tgtASL", "_fov"];

    _cam camSetPos (ASLToAGL _posASL);
    _cam camSetTarget (ASLToAGL _tgtASL);
    _cam camSetFov _fov;
    _cam camCommit 0;
};

LL_fnc_camRig = {
    params ["_cam", "_heli", "_off", "_tgtOff", "_fov"];

    _cam camSetPos (_heli modelToWorldVisual _off);
    _cam camSetTarget (_heli modelToWorldVisual _tgtOff);
    _cam camSetFov _fov;
    _cam camCommit 0;
};

LL_fnc_introHeliPath = {
    params ["_t"];

    private _tt = (_t max 0) min 29.11;
    private _tau = (_tt min 21.91) / 21.91;
    private _dist = 320 * (1 - (1.5 * _tau) + (0.5 * _tau * _tau * _tau));
    private _vh = 21.906 * (1 - (_tau * _tau));
    private _descended = 0;
    private _vv = 0;

    if (_tt <= 21.91) then {
        _descended = (0.9 * _tt) + ((0.95 / 21.91) * _tt * _tt);
        _vv = 0.9 + ((1.9 / 21.91) * _tt);
    } else {
        private _l = _tt - 21.91;
        _descended = 40.53 + (2.8 * _l) - (0.5 * (2.41 / 7.2) * _l * _l);
        _vv = 2.8 - ((2.41 / 7.2) * _l);
    };

    [_dist, (52 - _descended) max 0, _vh, -_vv]
};

LL_fnc_introHeliStep = {
    params ["_heli", "_elapsed", "_destPos", "_lzASL", "_inboundDir", "_heliHeading"];

    if (isNull _heli) exitWith {};

    if (_elapsed >= 29.11) exitWith {
        private _up = surfaceNormal _destPos;
        private _right = [sin (_heliHeading + 90), cos (_heliHeading + 90), 0];
        private _fwd = vectorNormalized (_up vectorCrossProduct _right);
        _heli setPosASL _lzASL;
        _heli setVectorDirAndUp [_fwd, _up];
        _heli setVelocity [0, 0, 0];
    };

    private _p = [_elapsed] call LL_fnc_introHeliPath;
    _p params ["_dist", "_alt", "_vh", "_vv"];

    private _pLater = [_elapsed + 0.25] call LL_fnc_introHeliPath;
    private _decel = (_vh - (_pLater select 2)) / 0.25;
    private _pitch = ((((_decel * 5) max (-3)) min 9) * (((_vh / 4) min 1) max 0));

    private _pos = _destPos getPos [_dist, _inboundDir];
    _pos set [2, (_lzASL select 2) + _alt];

    private _dirV = [sin _heliHeading * cos _pitch, cos _heliHeading * cos _pitch, sin _pitch];
    private _upV = [(-(sin _heliHeading)) * sin _pitch, (-(cos _heliHeading)) * sin _pitch, cos _pitch];

    _heli setPosASL _pos;
    _heli setVectorDirAndUp [_dirV, _upV];
    _heli setVelocity [sin _heliHeading * _vh, cos _heliHeading * _vh, _vv];
};

LL_fnc_pickApproachDir = {
    params ["_dest", "_cruiseASL", ["_dist", 1500]];

    private _good = [];
    private _bestDir = random 360;
    private _bestClear = -1e6;

    for "_k" from 0 to 11 do {
        private _dir = _k * 30;
        private _clear = 1e6;
        for "_d" from 100 to _dist step 100 do {
            _clear = _clear min (_cruiseASL - (getTerrainHeightASL (_dest getPos [_d, _dir])));
        };
        if (_clear >= 60) then { _good pushBack _dir; };
        if (_clear > _bestClear) then { _bestClear = _clear; _bestDir = _dir; };
    };

    if (count _good > 0) then { (selectRandom _good) + (random 20) - 10 } else { _bestDir }
};

LL_fnc_inWorldBounds = {
    params ["_pos", ["_margin", 250]];

    (_pos select 0) >= _margin && { (_pos select 0) <= (worldSize - _margin) } &&
    { (_pos select 1) >= _margin } && { (_pos select 1) <= (worldSize - _margin) }
};

LL_fnc_pickIntroStart = {
    params ["_dest", "_cruiseASL", ["_preferredDist", 1800]];

    private _margin = 250;
    private _dists = [1800, 1500, 1250, 1000, 800] select { _x <= _preferredDist };
    if (_dists isEqualTo []) then { _dists = [_preferredDist]; };

    private _result = [];
    private _bestDir = -1;
    private _bestDist = 0;
    private _bestClear = -1e6;

    {
        private _dist = _x;
        private _good = [];

        for "_k" from 0 to 11 do {
            private _dir = _k * 30;
            if ([_dest getPos [_dist, _dir], _margin] call LL_fnc_inWorldBounds) then {
                private _clear = 1e6;
                for "_d" from 100 to _dist step 100 do {
                    _clear = _clear min (_cruiseASL - (getTerrainHeightASL (_dest getPos [_d, _dir])));
                };
                if (_clear >= 60) then { _good pushBack _dir; };
                if (_clear > _bestClear) then { _bestClear = _clear; _bestDir = _dir; _bestDist = _dist; };
            };
        };

        if (count _good > 0) exitWith {
            private _dir = selectRandom _good;
            for "_j" from 1 to 6 do {
                private _jittered = (_dir + (random 20) - 10 + 360) % 360;
                if ([_dest getPos [_dist, _jittered], _margin] call LL_fnc_inWorldBounds) exitWith { _dir = _jittered; };
            };
            _result = [_dir, _dist];
        };
    } forEach _dists;

    if (_result isEqualTo [] && { _bestDir >= 0 }) then { _result = [_bestDir, _bestDist]; };

    if (_result isEqualTo []) then {
        private _center = [worldSize / 2, worldSize / 2, 0];
        private _dir = _dest getDir _center;
        private _dist = ((_dest distance2D _center) - 100) max 300 min _preferredDist;
        _result = [_dir, _dist];
    };

    private _pos = _dest getPos [_result select 1, _result select 0];
    _pos set [0, ((_pos select 0) max 50) min (worldSize - 50)];
    _pos set [1, ((_pos select 1) max 50) min (worldSize - 50)];

    [_result select 0, _result select 1, _pos]
};

LL_fnc_whip = {
    params ["_pp", ["_amount", 5], ["_time", 0.35]];
    _pp ppEffectAdjust [_amount];
    _pp ppEffectCommit 0;
    _pp ppEffectAdjust [0];
    _pp ppEffectCommit _time;
};

true;
