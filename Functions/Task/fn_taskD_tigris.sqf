if (!isServer) exitWith {};

params [
    ["_locMarker", "", [""]]
];

if (_locMarker == "" || { _locMarker == "init" } || { !(_locMarker in allMapMarkers) }) exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
    false
};

private _vehClass = "";
{
    if (isClass (configFile >> "CfgVehicles" >> _x)) exitWith {
        _vehClass = _x;
    };
} forEach ["O_T_APC_Tracked_02_AA_ghex_F", "O_APC_Tracked_02_AA_F"];

if (_vehClass == "") exitWith {
    missionNamespace setVariable ["LL_g_taskInProgress", false, true];
    false
};

private _centerPos = getMarkerPos _locMarker;
private _radius = (markerSize _locMarker) select 0;
if (_radius == 0) then { _radius = 250; };

private _usedPositions = missionNamespace getVariable ["LL_g_usedTaskPos", []];
private _spot1Data = [_centerPos, 10, (_radius min 210) max 120, 10.0, _usedPositions, 25] call LL_fnc_findVehicleSpot;
_spot1Data params ["_posVeh1", "_dirVeh1"];

private _tigrisPositions = [_posVeh1];
private _tigrisDirs = [_dirVeh1];

if (selectRandom [1, 2] == 2) then {
    private _spot2Data = [_posVeh1, 90, 150, 9.0, _usedPositions + [_posVeh1], 60] call LL_fnc_findVehicleSpot;
    private _spot2Pos = _spot2Data select 0;
    if (!(_spot2Pos isEqualTo [0, 0, 0]) && { _spot2Pos distance2D _posVeh1 >= 80 }) then {
        _tigrisPositions pushBack _spot2Pos;
        _tigrisDirs pushBack (_spot2Data select 1);
    };
};

private _nTigris = count _tigrisPositions;

{
    _x set [2, 0];
    {
        deleteVehicle _x;
    } forEach (nearestObjects [_x, ["Land_HelipadEmpty_F", "Helipad_Invisible_F"], 16]);
    _usedPositions pushBack _x;
} forEach _tigrisPositions;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

private _posVeh = [0, 0, 0];
{
    _posVeh = [(_posVeh select 0) + ((_x select 0) / _nTigris), (_posVeh select 1) + ((_x select 1) / _nTigris), 0];
} forEach _tigrisPositions;

private _closeGuardConfigs = [
    [3, 15, 28, 0, "SAFE"],
    [3, 45, 78, 75, "SAFE"]
];
private _outerGuardConfigs = [
    [4, 95, 150, 35, "AWARE"],
    [4, 95, 150, 215, "AWARE"],
    [4, 165, 240, 125, "SAFE"],
    [4, 170, 250, 305, "SAFE"]
];
private _guardTypes = ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F", "O_G_Soldier_LAT_F"];

private _enemies = [];
private _groups = [];
{
    private _res = [_x, _closeGuardConfigs, "YELLOW", 0.15, _guardTypes, true] call LL_fnc_spawnEnemyPatrols;
    _enemies append (_res select 0);
    _groups append (_res select 1);
} forEach _tigrisPositions;
private _outerRes = [_posVeh, _outerGuardConfigs, "YELLOW", 0.15, _guardTypes, true] call LL_fnc_spawnEnemyPatrols;
_enemies append (_outerRes select 0);
_groups append (_outerRes select 1);

sleep 0.5;

private _dcaList = [];
{
    private _pos = _x;
    private _dca = createVehicle [_vehClass, _pos, [], 0, "CAN_COLLIDE"];
    _dca setDir (_tigrisDirs select _forEachIndex);
    _dca setPosATL _pos;
    _dca setVectorUp surfaceNormal _pos;
    _dca setVelocity [0, 0, 0];
    _dca allowDamage false;
    [_dca] spawn {
        params ["_v"];
        sleep 3;
        if (!isNull _v) then { _v allowDamage true; };
    };
    createVehicleCrew _dca;
    private _grpDca = group (driver _dca);
    if (isNull _grpDca) then { _grpDca = group (gunner _dca); };
    if (!isNull _grpDca && { side _grpDca != east }) then {
        private _newGrp = createGroup [east, true];
        (crew _dca) joinSilent _newGrp;
        _grpDca = _newGrp;
    };
    if (!isNull _grpDca) then {
        _grpDca setBehaviour "AWARE";
        _grpDca setCombatMode "RED";
        _groups pushBack _grpDca;
    };
    if (!isNull (driver _dca)) then {
        (driver _dca) disableAI "MOVE";
    };
    _dca lock 2;
    _dca setVariable ["LL_Task_Status", "WAIT"];
    _dca setVariable ["LL_IsCartelDCA", true, true];
    _dcaList pushBack _dca;
} forEach _tigrisPositions;

missionNamespace setVariable ["LL_Task08_Targets", _dcaList, true];
missionNamespace setVariable ["LL_Heli_Jammed", true, true];
missionNamespace setVariable ["LL_TaskDTigris_Finished", false, true];

private _subVehicles = [];
{
    private _sub = format ["task_tigris_veh_%1", _forEachIndex + 1];
    _subVehicles pushBack _sub;
    private _title = localize "STR_LL_Task_08_Title";
    if (_nTigris > 1) then {
        _title = format ["%1 (%2/%3)", _title, _forEachIndex + 1, _nTigris];
    };
    [
        [west, independent],
        [_sub],
        [
            localize "STR_LL_Task_08_Desc",
            _title,
            ""
        ],
        [_x, true],
        "AUTOASSIGNED",
        _nTigris - _forEachIndex + 2,
        true,
        "destroy",
        false
    ] call BIS_fnc_taskCreate;
    call LL_fnc_saveProgress;
} forEach _dcaList;

[_subVehicles select 0, true] call BIS_fnc_taskSetCurrent;

{
    [_x, _subVehicles select _forEachIndex] spawn {
        params ["_dca", "_sub"];
        waitUntil { sleep 1; isNull _dca || { !alive _dca } };
        if (([_sub] call BIS_fnc_taskState) != "FAILED") then {
            [_sub, "SUCCEEDED", true] call BIS_fnc_taskSetState;
        };
    };
} forEach _dcaList;

["STR_LL_Diary_Task08_Title", "STR_LL_Diary_Task08_Text"] call LL_fnc_addTaskDiary;
["STR_LL_Task_08_ClearAirspace"] remoteExec ["LL_fnc_radioMessage", 0];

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

{ [_x] call _addActionCode; } forEach _dcaList;

[_posVeh, _dcaList, _subVehicles, _enemies, _groups] spawn {
    params ["_posVeh", "_dcaList", "_subVehicles", "_enemies", "_groups"];

    private _anyAlive = { ({ !isNull _x && { alive _x } } count _dcaList) > 0 };
    private _nTigris = count _subVehicles;

    private _delay = 1200 + random 600;
    private _startTime = time;
    private _endTime = _startTime + _delay;

    private _lastMin = -1;
    while { time < _endTime && { call _anyAlive } && { !(missionNamespace getVariable ["LL_TaskDTigris_Finished", false]) } } do {
        private _timeLeft = _endTime - time;
        private _min = ceil (_timeLeft / 60);

        if (_min != _lastMin) then {
            _lastMin = _min;
            if (_min == 10 || { _min == 2 }) then {
                ["STR_LL_Task_08_Reminder"] remoteExec ["LL_fnc_radioMessage", 0];
            };
            {
                private _curState = [_x] call BIS_fnc_taskState;
                if (!(_curState in ["SUCCEEDED", "FAILED"])) then {
                    private _timerStr = format ["ETA %1 min", _min];
                    private _n = _forEachIndex + 1;
                    private _label = if (_nTigris > 1) then { format [" (%1/%2)", _n, _nTigris] } else { "" };
                    [_x, [localize "STR_LL_Task_08_Desc", format ["%1%2 - %3", localize "STR_LL_Task_08_Title", _label, _timerStr], ""]] call BIS_fnc_taskSetDescription;
                };
            } forEach _subVehicles;
        };
        sleep 1;
    };

    if (missionNamespace getVariable ["LL_TaskDTigris_Finished", false]) exitWith {};

    if (call _anyAlive) then {
        ["STR_LL_Task_08_Plane_Incoming"] remoteExec ["LL_fnc_radioMessage", 0];

        private _angleIn = random 360;
        private _dist = 3000;
        private _spawnPos = _posVeh getPos [_dist, _angleIn];
        _spawnPos set [2, 220];
        private _targetPos = _posVeh getPos [_dist, _angleIn + 180];
        _targetPos set [2, 220];

        private _grpPlane = createGroup [west, true];
        private _planeClass = "B_T_VTOL_01_infantry_F";
        private _plane = createVehicle [_planeClass, _spawnPos, [], 0, "FLY"];
        _plane setPosATL _spawnPos;
        _plane setDir (_spawnPos getDir _posVeh);
        _plane setVelocityModelSpace [0, 150, 0];
        _plane flyInHeight 220;
        _plane allowDamage true;
        createVehicleCrew _plane;
        (crew _plane) joinSilent _grpPlane;
        { _x allowDamage true; } forEach (crew _plane);
        _grpPlane setBehaviour "CARELESS";
        _grpPlane setCombatMode "BLUE";
        _grpPlane setSpeedMode "NORMAL";

        private _wp1 = _grpPlane addWaypoint [_posVeh, 0];
        _wp1 setWaypointType "MOVE";
        _wp1 setWaypointSpeed "NORMAL";
        _wp1 setWaypointBehaviour "CARELESS";
        private _wp2 = _grpPlane addWaypoint [_targetPos, 0];
        _wp2 setWaypointType "MOVE";

        private _flightEnd = time + 150;
        waitUntil { sleep 2; !alive _plane || { _plane distance2D _targetPos < 500 } || { time > _flightEnd } };

        private _cargoSurvived = alive _plane;
        if (!_cargoSurvived) then {
            ["STR_LL_Task_08_Plane_ShotDown"] remoteExec ["LL_fnc_radioMessage", 0];
            {
                if (([_x] call BIS_fnc_taskState) != "SUCCEEDED") then {
                    [_x, "FAILED", true] call BIS_fnc_taskSetState;
                };
            } forEach _subVehicles;
        } else {
            ["STR_LL_Task_08_Plane_Safe"] remoteExec ["LL_fnc_radioMessage", 0];
            { deleteVehicle _x; } forEach (crew _plane);
            deleteVehicle _plane;
        };
        deleteGroup _grpPlane;

        if (_cargoSurvived) then {
            {
                if (([_x] call BIS_fnc_taskState) != "SUCCEEDED") then {
                    [_x, "SUCCEEDED", true] call BIS_fnc_taskSetState;
                };
            } forEach _subVehicles;
        };
        missionNamespace setVariable ["LL_TaskDTigris_Finished", true, true];
        missionNamespace setVariable ["LL_g_taskInProgress", false, true];
    } else {
        {
            if (([_x] call BIS_fnc_taskState) != "SUCCEEDED") then {
                [_x, "SUCCEEDED", true] call BIS_fnc_taskSetState;
            };
        } forEach _subVehicles;
        missionNamespace setVariable ["LL_TaskDTigris_Finished", true, true];
        missionNamespace setVariable ["LL_g_taskInProgress", false, true];
        missionNamespace setVariable ["LL_Heli_Jammed", false, true];
        ["STR_LL_Heli_Action_Unjammed"] remoteExec ["LL_fnc_radioMessage", 0];

        [_posVeh] spawn {
            params ["_posVeh"];
            sleep 10;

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

            createVehicleCrew _plane;
            private _planeCrew = crew _plane;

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

                ["STR_LL_Task_08_Plane_Safe"] remoteExec ["LL_fnc_radioMessage", 0];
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
    {
        if (!isNull _x) then {
            { if (!isNull _x && { alive _x } && { !(_x in _allEnemies) }) then { _allEnemies pushBack _x; }; } forEach (crew _x);
        };
    } forEach _dcaList;
    if (count _allEnemies > 0) then {
        [_allEnemies] spawn LL_fnc_taskCleanup;
    };
    if (missionNamespace getVariable ["LL_Heli_Jammed", false]) then {
        waitUntil { sleep 2; !(call _anyAlive) };
        missionNamespace setVariable ["LL_Heli_Jammed", false, true];
        ["STR_LL_Heli_Action_Unjammed"] remoteExec ["LL_fnc_radioMessage", 0];
    };
};
