if (!isServer) exitWith {};

params [
    ["_locMarker", "", [""]]
];

if (_locMarker == "" || { _locMarker == "init" } || { !(_locMarker in allMapMarkers) }) exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
    false
};

private _centerPos = getMarkerPos _locMarker;
private _radius = (markerSize _locMarker) select 0;
if (_radius == 0) then { _radius = 250; };

private _usedPositions = missionNamespace getVariable ["LL_g_usedTaskPos", []];
private _spot1Data = [_centerPos, 10, (_radius min 210) max 120, 10.0, _usedPositions, 25] call LL_fnc_findVehicleSpot;
_spot1Data params ["_posVeh1", "_dirVeh1"];

private _posVeh2 = [];
private _dirVeh2 = _dirVeh1;
private _vehTerrainObjs = ["TREE", "SMALL TREE", "ROCK", "ROCKS", "BUILDING", "HOUSE", "WALL", "FENCE", "POWER LINES", "POLE", "TRANSMISSION TOWER"];
private _vehNearbyObjs = ["House", "Building", "Strategic", "NonStrategic", "Ruins", "Thing", "AllVehicles"];

{
    private _sideTest = _posVeh1 getPos [11.5, (_dirVeh1 + _x + 360) % 360];
    if (
        !surfaceIsWater _sideTest &&
        { ((surfaceNormal _sideTest) select 2) >= 0.94 } &&
        { abs ((getTerrainHeightASL _sideTest) - (getTerrainHeightASL _posVeh1)) <= 0.9 } &&
        { count (nearestTerrainObjects [_sideTest, _vehTerrainObjs, 7.5, false, true]) == 0 } &&
        { count (nearestObjects [_sideTest, _vehNearbyObjs, 7.5]) == 0 }
    ) exitWith {
        _posVeh2 = _sideTest;
    };
} forEach [90, -90];

if (_posVeh2 isEqualTo []) then {
    private _spot2Data = [_posVeh1, 14, 90, 9.0, _usedPositions + [_posVeh1], 14] call LL_fnc_findVehicleSpot;
    _posVeh2 = _spot2Data select 0;
    _dirVeh2 = _spot2Data select 1;
};

{
    deleteVehicle _x;
} forEach ((nearestObjects [_posVeh1, ["Land_HelipadEmpty_F", "Helipad_Invisible_F"], 16]) + (nearestObjects [_posVeh2, ["Land_HelipadEmpty_F", "Helipad_Invisible_F"], 16]));

_posVeh1 set [2, 0];
_posVeh2 set [2, 0];
private _posVeh = [
    ((_posVeh1 select 0) + (_posVeh2 select 0)) / 2,
    ((_posVeh1 select 1) + (_posVeh2 select 1)) / 2,
    0
];

_usedPositions pushBack _posVeh1;
_usedPositions pushBack _posVeh2;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

private _guardConfigs = [
    [3, 15, 28, 0, "SAFE"],
    [3, 18, 32, 180, "SAFE"],
    [3, 45, 78, 75, "SAFE"],
    [3, 50, 82, 255, "SAFE"],
    [4, 95, 150, 35, "AWARE"],
    [4, 95, 150, 215, "AWARE"],
    [4, 165, 240, 125, "SAFE"],
    [4, 170, 250, 305, "SAFE"]
];

private _patrolRes = [_posVeh, _guardConfigs, "YELLOW", 0.15, ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F", "O_G_Soldier_LAT_F"], true] call LL_fnc_spawnEnemyPatrols;
private _enemies = _patrolRes select 0;
private _groups = _patrolRes select 1;

sleep 0.5;

private _vehClass = "I_Truck_02_MRL_F";

private _dca1 = createVehicle [_vehClass, _posVeh1, [], 0, "CAN_COLLIDE"];
_dca1 setDir _dirVeh1;
_dca1 setPosATL _posVeh1;
_dca1 setVectorUp surfaceNormal _posVeh1;
_dca1 setVelocity [0, 0, 0];
_dca1 allowDamage false;
[_dca1] spawn {
    params ["_v"];
    sleep 3;
    if (!isNull _v) then { _v allowDamage true; };
};

private _dca2 = createVehicle [_vehClass, _posVeh2, [], 0, "CAN_COLLIDE"];
_dca2 setDir _dirVeh2;
_dca2 setPosATL _posVeh2;
_dca2 setVectorUp surfaceNormal _posVeh2;
_dca2 setVelocity [0, 0, 0];
_dca2 allowDamage false;
[_dca2] spawn {
    params ["_v"];
    sleep 3;
    if (!isNull _v) then { _v allowDamage true; };
};

_dca1 setFuel 0;
_dca2 setFuel 0;
_dca1 lock 2;
_dca2 lock 2;
_dca1 setVariable ["LL_Task_Status", "WAIT"];
_dca2 setVariable ["LL_Task_Status", "WAIT"];
_dca1 setVariable ["LL_IsCartelDCA", true, true];
_dca2 setVariable ["LL_IsCartelDCA", true, true];

missionNamespace setVariable ["LL_Task08_Targets", [_dca1, _dca2], true];
missionNamespace setVariable ["LL_Heli_Jammed", true, true];
missionNamespace setVariable ["LL_TaskDTigris_Finished", false, true];

private _subVehicles = "task_tigris_vehicles";
private _subVeh1 = "task_tigris_veh_1";
private _subVeh2 = "task_tigris_veh_2";

[
    [west, independent],
    ["task_tigris"],
    [
        localize "STR_LL_Task_08_Desc",
        localize "STR_LL_Task_08_Title",
        ""
    ],
    _posVeh,
    "AUTOASSIGNED",
    5,
    true,
    "destroy",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

[
    [west, independent],
    [_subVehicles, "task_tigris"],
    [
        localize "STR_LL_Task_08_MarkerVehicles",
        localize "STR_LL_Task_08_MarkerVehicles",
        ""
    ],
    _posVeh,
    "AUTOASSIGNED",
    4,
    true,
    "destroy",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

[
    [west, independent],
    [_subVeh1, _subVehicles],
    [
        localize "STR_LL_Task_08_MarkerVehicles",
        format ["%1 #1", localize "STR_LL_Task_08_MarkerVehicles"],
        ""
    ],
    [_dca1, true],
    "AUTOASSIGNED",
    3,
    true,
    "destroy",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

[
    [west, independent],
    [_subVeh2, _subVehicles],
    [
        localize "STR_LL_Task_08_MarkerVehicles",
        format ["%1 #2", localize "STR_LL_Task_08_MarkerVehicles"],
        ""
    ],
    [_dca2, true],
    "AUTOASSIGNED",
    3,
    true,
    "destroy",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

[_subVehicles, true] call BIS_fnc_taskSetCurrent;

[_dca1, _subVeh1] spawn {
    params ["_dca", "_sub"];
    waitUntil { sleep 1; isNull _dca || { !alive _dca } };
    [_sub, "SUCCEEDED", true] call BIS_fnc_taskSetState;
};

[_dca2, _subVeh2] spawn {
    params ["_dca", "_sub"];
    waitUntil { sleep 1; isNull _dca || { !alive _dca } };
    [_sub, "SUCCEEDED", true] call BIS_fnc_taskSetState;
};

["STR_LL_Diary_Task08_Title", "STR_LL_Diary_Task08_Text"] call LL_fnc_addTaskDiary;

private _addActionCode = {
    params ["_target"];
    [
        _target,
        format ["<t color='#FFFF00'>%1</t>", localize "STR_LL_Task_D_Transmission_Action"],
        {
            params ["_target", "_caller"];

            private _pos = getPosATL _target;
            private _charge = createVehicle ["DemoCharge_F", _pos, [], 0, "CAN_COLLIDE"];
            _charge attachTo [_target, [0, -2.0, 0.4]];
            _charge setVectorUp [0, 0, 1];

            [_target, _charge] spawn {
                params ["_veh", "_charge"];

                private _light = "#lightpoint" createVehicleLocal (getPosATL _charge);
                _light attachTo [_charge, [0, 0, 0.15]];
                _light setLightColor [1.0, 0.45, 0.05];
                _light setLightAmbient [0.25, 0.1, 0.02];
                _light setLightBrightness 0.15;
                _light setLightAttenuation [0.5, 1, 0, 0.5, 1, 5];
                _light setLightDayLight true;
                _light setLightUseFlare true;
                _light setLightFlareSize 0.25;
                _light setLightFlareMaxDistance 60;

                private _elapsed = 0;
                while { _elapsed < 25 && { !isNull _veh } && { !isNull _charge } && { alive _veh } } do {
                    sleep 1;
                    _elapsed = _elapsed + 1;
                };

                private _steps = [
                    [4, 1.5, 1.0],
                    [5, 0.8, 1.1],
                    [6, 0.5, 1.2],
                    [6, 0.22, 1.35],
                    [10, 0.1, 1.5]
                ];

                {
                    _x params ["_count", "_interval", "_pitch"];
                    for "_i" from 1 to _count do {
                        if (isNull _veh || { isNull _charge } || { !alive _veh }) exitWith {};
                        playSound3D ["A3\Sounds_F\sfx\beep_target.wss", _charge, false, getPosASL _charge, 1.5, _pitch, 75];
                        if (!isNull _light) then { _light setLightBrightness 0.5; };
                        sleep 0.06;
                        if (!isNull _light) then { _light setLightBrightness 0.15; };
                        sleep ((_interval - 0.06) max 0.01);
                    };
                    if (isNull _veh || { isNull _charge } || { !alive _veh }) exitWith {};
                } forEach _steps;

                if (!isNull _light) then { deleteVehicle _light; };
                if (!isNull _charge) then { deleteVehicle _charge; };

                if (!isNull _veh && { alive _veh }) then {
                    private _expPos = getPosATL _veh;
                    "Bo_GBU12_LGB" createVehicle _expPos;
                    "HelicopterExploBig" createVehicle _expPos;
                    _veh setDamage 1;
                };
            };
        },
        7
    ] call LL_fnc_taskActionRegister;
};

[_dca1] call _addActionCode;
[_dca2] call _addActionCode;

[_posVeh, _dca1, _dca2, _subVehicles, _enemies, _groups] spawn {
    params ["_posVeh", "_dca1", "_dca2", "_subVehicles", "_enemies", "_groups"];

    private _delay = 1200 + random 600;
    private _startTime = time;
    private _endTime = _startTime + _delay;

    private _lastMin = -1;
    while { time < _endTime && { (alive _dca1 && { !isNull _dca1 }) || { alive _dca2 && { !isNull _dca2 } } } && { !(missionNamespace getVariable ["LL_TaskDTigris_Finished", false]) } } do {
        private _timeLeft = _endTime - time;
        private _min = ceil (_timeLeft / 60);

        if (_min != _lastMin) then {
            _lastMin = _min;
            private _curState = [_subVehicles] call BIS_fnc_taskState;
            if (!(_curState in ["SUCCEEDED", "FAILED"])) then {
                private _timerStr = format ["ETA %1 min", _min];
                [_subVehicles, [localize "STR_LL_Task_08_Desc", format ["%1 (%2)", localize "STR_LL_Task_08_MarkerVehicles", _timerStr], ""]] call BIS_fnc_taskSetDescription;
            };
        };
        sleep 1;
    };

    if (missionNamespace getVariable ["LL_TaskDTigris_Finished", false]) exitWith {};

    if ((alive _dca1 && { !isNull _dca1 }) || { alive _dca2 && { !isNull _dca2 } }) then {
        ["STR_LL_Task_08_Plane_Incoming"] spawn LL_fnc_radioMessage;

        private _angleIn = random 360;
        private _dist = 3000;
        private _spawnPos = _posVeh getPos [_dist, _angleIn];
        _spawnPos set [2, 600];
        private _targetPos = _posVeh getPos [_dist, _angleIn + 180];
        _targetPos set [2, 300];

        private _grpPlane = createGroup [independent, true];
        private _planeClass = "B_T_VTOL_01_infantry_F";
        private _plane = createVehicle [_planeClass, _spawnPos, [], 0, "FLY"];
        _plane setPosASL _spawnPos;
        _plane setDir (_spawnPos getDir _posVeh);
        _plane setVelocityModelSpace [0, 150, 0];
        _plane flyInHeight 300;
        createVehicleCrew _plane;
        (crew _plane) joinSilent _grpPlane;

        private _wp1 = _grpPlane addWaypoint [_posVeh, 0];
        _wp1 setWaypointType "MOVE";
        _wp1 setWaypointSpeed "NORMAL";
        _wp1 setWaypointBehaviour "CARELESS";
        private _wp2 = _grpPlane addWaypoint [_targetPos, 0];
        _wp2 setWaypointType "MOVE";

        waitUntil { sleep 2; !alive _plane || { _plane distance2D _targetPos < 500 } };

        if (!alive _plane) then {
            ["STR_LL_Task_08_Plane_ShotDown"] spawn LL_fnc_radioMessage;
        };

        [_subVehicles, [localize "STR_LL_Task_08_Desc", localize "STR_LL_Task_08_MarkerVehicles", ""]] call BIS_fnc_taskSetDescription;
        [_subVehicles, "FAILED", true] call BIS_fnc_taskSetState;
        ["task_tigris", "FAILED", true] call BIS_fnc_taskSetState;
        missionNamespace setVariable ["LL_TaskDTigris_Finished", true, true];
        missionNamespace setVariable ["LL_g_taskInProgress", false, true];

        if (alive _plane) then {
            { deleteVehicle _x; } forEach (crew _plane);
            deleteVehicle _plane;
        };
        deleteGroup _grpPlane;
    } else {
        [_subVehicles, [localize "STR_LL_Task_08_Desc", localize "STR_LL_Task_08_MarkerVehicles", ""]] call BIS_fnc_taskSetDescription;
        [_subVehicles, "SUCCEEDED", true] call BIS_fnc_taskSetState;
        ["task_tigris", [localize "STR_LL_Task_08_Desc", localize "STR_LL_Task_08_Title", ""]] call BIS_fnc_taskSetDescription;
        ["task_tigris", "SUCCEEDED", true] call BIS_fnc_taskSetState;
        missionNamespace setVariable ["LL_TaskDTigris_Finished", true, true];
        missionNamespace setVariable ["LL_g_taskInProgress", false, true];
        missionNamespace setVariable ["LL_Heli_Jammed", false, true];
        ["STR_LL_Heli_Action_Unjammed"] spawn LL_fnc_radioMessage;

        [_posVeh] spawn {
            params ["_posVeh"];
            sleep 10;
            ["STR_LL_Task_08_Plane_Incoming"] spawn LL_fnc_radioMessage;

            private _angleIn = random 360;
            private _dist = 2800;
            private _spawnPos = _posVeh getPos [_dist, _angleIn];
            _spawnPos set [2, 100];

            private _planeClass = "B_T_VTOL_01_infantry_F";
            private _plane = createVehicle [_planeClass, _spawnPos, [], 0, "FLY"];
            _plane setPosATL _spawnPos;
            _plane setDir (_spawnPos getDir _posVeh);
            _plane setVelocityModelSpace [0, 140, 0];
            _plane flyInHeight 100;
            _plane allowDamage false;

            createVehicleCrew _plane;
            private _planeCrew = crew _plane;
            { _x allowDamage false; } forEach _planeCrew;

            private _grpPlane = group driver _plane;
            _grpPlane setBehaviour "CARELESS";
            _grpPlane setCombatMode "BLUE";
            _grpPlane setSpeedMode "FULL";

            _plane doMove _posVeh;

            private _flyStartTime = time;
            waitUntil {
                sleep 1;
                isNull _plane || { !alive _plane } || { _plane distance2D _posVeh < 300 } || { time - _flyStartTime > 60 }
            };

            if (!isNull _plane && { alive _plane }) then {
                private _exitPos = _posVeh getPos [4000, _spawnPos getDir _posVeh];
                _exitPos set [2, 250];
                _plane doMove _exitPos;
                _plane flyInHeight 250;

                waitUntil {
                    sleep 1;
                    isNull _plane || { !alive _plane } || { _plane distance2D _posVeh > 3200 } || { time - _flyStartTime > 130 }
                };

                ["STR_LL_Task_08_Plane_Safe"] spawn LL_fnc_radioMessage;
            };

            if (!isNull _plane) then {
                { deleteVehicle _x; } forEach (crew _plane);
                deleteVehicle _plane;
            };
            if (!isNull _grpPlane) then {
                deleteGroup _grpPlane;
            };
        };
    };

    private _allEnemies = [];
    { if (!isNull _x && { alive _x }) then { _allEnemies pushBack _x; }; } forEach _enemies;
    if (!isNull _dca1) then {
        { if (!isNull _x && { alive _x } && { !(_x in _allEnemies) }) then { _allEnemies pushBack _x; }; } forEach (crew _dca1);
    };
    if (!isNull _dca2) then {
        { if (!isNull _x && { alive _x } && { !(_x in _allEnemies) }) then { _allEnemies pushBack _x; }; } forEach (crew _dca2);
    };
    if (count _allEnemies > 0) then {
        [_allEnemies] spawn LL_fnc_taskCleanup;
    };
    missionNamespace setVariable ["LL_Heli_Jammed", false, true];
};
