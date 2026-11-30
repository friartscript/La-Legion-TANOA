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
        private _fbPos = [_centerPos, 40, (_radius min 160), -1, 360, 3.0, 0.90] call LL_fnc_findSafeLandPos;
        private _dummyLogic = "Logic" createVehicleLocal _fbPos;
        _validSpawnPoints pushBack _dummyLogic;
    };
};

private _numRadios = (1 + floor (random 2)) min (count _validSpawnPoints);
private _shuffled = _validSpawnPoints call BIS_fnc_arrayShuffle;
private _selectedLogics = _shuffled select [0, _numRadios];

private _sitePrimary = missionNamespace getVariable [format ["LL_g_sitePrimaryPos_%1", _locMarker], []];
if (count _sitePrimary == 3) then {
    private _pLogicMatches = _validSpawnPoints select { (getPosATL _x) distance2D _sitePrimary < 2 };
    if (count _pLogicMatches > 0) then {
        private _pLogic = _pLogicMatches select 0;
        private _others = _validSpawnPoints select { _x != _pLogic && { (getPosATL _x) distance2D _sitePrimary >= 25 } };
        if (count _others == 0) then { _others = _validSpawnPoints - [_pLogic]; };
        _selectedLogics = [_pLogic] + (_others select [0, _numRadios - 1]);
    };
};

private _resolvedRadios = [];
private _avoidRadioPos = +_usedPositions;
{
    private _logic = _x;
    _logic setVariable ["LL_logic_occupied", true];
    private _candPos = getPosATL _logic;
    if (_candPos isEqualTo [0, 0, 0]) then { _candPos = getPos _logic; };
    private _candDir = _logic getVariable ["LL_spot_dir", getDir _logic];

    private _nearBldg = nearestBuilding _candPos;
    private _useIndoor = false;
    if (!isNull _nearBldg && { _candPos distance2D _nearBldg < 30 }) then {
        private _cfg = configFile >> "CfgVehicles" >> (typeOf _nearBldg);
        private _numDoors = if (isClass _cfg) then { getNumber (_cfg >> "numberOfDoors") } else { 0 };
        private _ref = [_candPos, _nearBldg] call LL_fnc_findIndoorSpot;
        _ref params ["_refPos", "_openDir", "_minClr"];

        private _hasExit = _numDoors > 0;
        if (!_hasExit) then {
            private _spASL = ATLToASL [_refPos select 0, _refPos select 1, (_refPos select 2) + 1.0];
            for "_deg" from 0 to 315 step 45 do {
                private _outASL = ATLToASL [
                    (_refPos select 0) + (sin _deg * 8),
                    (_refPos select 1) + (cos _deg * 8),
                    (_refPos select 2) + 1.0
                ];
                if (!lineIntersects [_spASL, _outASL]) exitWith { _hasExit = true; };
            };
        };

        if (_hasExit && { _minClr >= 0.72 }) then {
            _candPos = _refPos;
            _candDir = _openDir;
            _useIndoor = true;
        };

        if (_numDoors > 0) then {
            for "_d" from 1 to _numDoors do {
                _nearBldg setVariable [format ["bis_disabled_Door_%1", _d], 0, true];
            };
        };
    };

    if (!_useIndoor) then {
        private _extSpot = [_centerPos, 15, (_radius min 140), 4.5, _avoidRadioPos, 25] call LL_fnc_findVehicleSpot;
        _candPos = _extSpot select 0;
        _candDir = _extSpot select 1;
        _candPos set [2, 0];
    };

    _avoidRadioPos pushBack _candPos;
    _usedPositions pushBack _candPos;
    _resolvedRadios pushBack [_candPos, _candDir];
} forEach _selectedLogics;
missionNamespace setVariable ["LL_g_usedTaskPos", _usedPositions];

missionNamespace setVariable ["LL_TaskD_Trans_AllUnits", [], true];
missionNamespace setVariable ["LL_TaskD_Trans_Destroyed", 0, true];
missionNamespace setVariable ["LL_TaskD_Trans_Total", _numRadios, true];

private _firstLogicPos = (_resolvedRadios select 0) select 0;

[
    [west, independent],
    ["task_d_transmission"],
    [
        localize "STR_LL_Task_D_Transmission_Desc",
        localize "STR_LL_Task_D_Transmission_Title",
        localize "STR_LL_Task_D_Transmission_Marker"
    ],
    _firstLogicPos,
    "AUTOASSIGNED",
    5,
    true,
    "destroy",
    false
] call BIS_fnc_taskCreate;
call LL_fnc_saveProgress;

["STR_LL_Diary_TaskD_Transmission_Title", "STR_LL_Diary_TaskD_Transmission_Text"] call LL_fnc_addTaskDiary;

for "_i" from 0 to (_numRadios - 1) do {
    (_resolvedRadios select _i) params ["_spawnPos", "_spawnDir"];

    private _transPatrols = [
        [3, 12, 28, 0, "SAFE"],
        [3, 42, 85, 120, "SAFE"],
        [3, 92, 165, 240, "AWARE"]
    ];
    private _patrolRes = [_spawnPos, _transPatrols, "YELLOW", 0.15, ["O_G_Soldier_F", "O_G_Soldier_GL_F", "O_G_Soldier_AR_F"], true] call LL_fnc_spawnEnemyPatrols;
    private _zoneGuards = _patrolRes select 0;

    private _allUnits = missionNamespace getVariable ["LL_TaskD_Trans_AllUnits", []];
    _allUnits append _zoneGuards;
    missionNamespace setVariable ["LL_TaskD_Trans_AllUnits", _allUnits, true];

    private _radioClass = "RuggedTerminal_01_communications_F";
    private _radio = createVehicle [_radioClass, _spawnPos, [], 0, "CAN_COLLIDE"];
    _radio setDir _spawnDir;
    _radio setPosATL _spawnPos;
    _radio setVectorUp [0, 0, 1];

    _radio allowDamage false;
    [_radio] spawn {
        params ["_r"];
        sleep 3;
        if (!isNull _r) then { _r allowDamage true; };
    };

    private _taskChildId = format ["task_d_transmission_radio_%1", _i];
    [
        [west, independent],
        [_taskChildId, "task_d_transmission"],
        [
            localize "STR_LL_Task_D_Transmission_Sub_Desc",
            localize "STR_LL_Task_D_Transmission_Sub_Title",
            localize "STR_LL_Task_D_Transmission_Sub_Marker"
        ],
        [_radio, true],
        "AUTOASSIGNED",
        4,
        true,
        "destroy",
        false
    ] call BIS_fnc_taskCreate;

    _radio setVariable ["LL_TaskD_Trans_ChildId", _taskChildId];
    [
        _radio,
        format ["<t color='#FFFF00'>%1</t>", localize "STR_LL_Task_D_Transmission_Action"],
        {
            params ["_radio", "_caller"];
            private _taskChildId = _radio getVariable "LL_TaskD_Trans_ChildId";

            private _pos = getPosATL _radio;
            private _charge = createVehicle ["DemoCharge_F", _pos, [], 0, "CAN_COLLIDE"];
            _charge attachTo [_radio, [0, 0, 0.2]];
            _charge setVectorUp [0, 0, 1];

            [_radio, _charge, _taskChildId] spawn {
                params ["_radio", "_charge", "_taskChildId"];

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
                while { _elapsed < 25 && !isNull _radio && !isNull _charge } do {
                    sleep 1;
                    _elapsed = _elapsed + 1;
                };

                private _steps = [
                    [4, 1.5, 1.0],
                    [5, 0.8, 1.1],
                    [6, 0.5, 1.2],
                    [6, 0.22, 1.35],
                    [7, 0.10, 1.5]
                ];

                {
                    _x params ["_count", "_interval", "_pitch"];
                    for "_j" from 1 to _count do {
                        if (isNull _radio || isNull _charge) exitWith {};

                        if (!isNull _light) then {
                            _light setLightBrightness 0.5;
                            _light setLightFlareSize 0.5;
                        };
                        playSound3D ["A3\Sounds_F\sfx\beep_target.wss", _charge, false, getPosASL _charge, 2.8, _pitch, 60];

                        sleep 0.06;
                        if (!isNull _light) then {
                            _light setLightBrightness 0.15;
                            _light setLightFlareSize 0.25;
                        };
                        sleep ((_interval - 0.06) max 0.01);
                    };
                    if (isNull _radio || isNull _charge) exitWith {};
                } forEach _steps;

                if (!isNull _light) then { deleteVehicle _light; };
                if (!isNull _charge) then { deleteVehicle _charge; };

                private _pos = getPosATL _radio;
                "Bo_GBU12_LGB" createVehicle _pos;

                if (!isNull _radio) then { deleteVehicle _radio; };

                [_taskChildId, "SUCCEEDED", true] call BIS_fnc_taskSetState;

                private _destroyed = (missionNamespace getVariable ["LL_TaskD_Trans_Destroyed", 0]) + 1;
                missionNamespace setVariable ["LL_TaskD_Trans_Destroyed", _destroyed, true];
                private _total = missionNamespace getVariable ["LL_TaskD_Trans_Total", 1];

                if (_destroyed >= _total) then {
                    ["task_d_transmission", "SUCCEEDED", true] call BIS_fnc_taskSetState;
                    missionNamespace setVariable ["LL_g_taskInProgress", false, true];

                    private _allUnits = missionNamespace getVariable ["LL_TaskD_Trans_AllUnits", []];
                    private _guards = _allUnits select { alive _x };
                    if (count _guards > 0) then {
                        [_guards] spawn LL_fnc_taskCleanup;
                    };
                } else {
                    for "_k" from 0 to (_total - 1) do {
                        private _candTask = format ["task_d_transmission_radio_%1", _k];
                        if ((_candTask call BIS_fnc_taskExists) && { (_candTask call BIS_fnc_taskState) != "SUCCEEDED" }) exitWith {
                            [_candTask, true] call BIS_fnc_taskSetCurrent;
                        };
                    };
                };
            };
        },
        4, false, true, 10
    ] call LL_fnc_taskActionRegister;
};
