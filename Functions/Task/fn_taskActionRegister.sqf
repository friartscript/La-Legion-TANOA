if (!isServer) exitWith {};

params ["_target", "_title", "_handler", "_distance", ["_hold", false], ["_animate", true], ["_priority", 6]];

_target setVariable ["LL_TaskAction_Handler", _handler];
_target setVariable ["LL_TaskAction_Distance", _distance];
_target setVariable ["LL_TaskAction_AllowDead", _hold];
_target setVariable ["LL_TaskAction_Triggered", false, true];

private _condition = format [
    "%1 && _this distance _target < %2 && !(_target getVariable ['LL_TaskAction_Triggered', false])",
    if (_hold) then { "!alive _target" } else { "alive _target" },
    _distance
];

if (_hold) then {
    [
        _target, _title,
        "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa",
        "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa",
        _condition,
        format ["!alive _target && _caller distance _target < %1 && !(_target getVariable ['LL_TaskAction_Triggered', false])", _distance],
        { (_this select 1) playActionNow "PutDown"; },
        {},
        {
            params ["_target", "_caller"];
            [_target, _caller] remoteExecCall ["LL_fnc_taskActionInvoke", 2];
        },
        {}, [], 1.5, 10, false, false
    ] remoteExec ["BIS_fnc_holdActionAdd", 0, _target];
} else {
    [
        _target,
        [
            _title,
            {
                params ["_target", "_caller", "_actionId", "_animate"];
                if (_animate) then { _caller playActionNow "PutDown"; };
                [_target, _caller] remoteExecCall ["LL_fnc_taskActionInvoke", 2];
            },
            _animate, _priority, true, true, "", _condition, _distance
        ]
    ] remoteExec ["addAction", 0, _target];
};
