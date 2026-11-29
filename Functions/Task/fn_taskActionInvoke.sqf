if (!isServer) exitWith {};

params [["_target", objNull, [objNull]], ["_caller", objNull, [objNull]]];

if (isNull _target || isNull _caller || {!isPlayer _caller} || {!alive _caller}) exitWith {};
if (isRemoteExecuted && {owner _caller != remoteExecutedOwner}) exitWith {
    diag_log "LL task action: caller does not belong to the requesting client";
};
if (_target getVariable ["LL_TaskAction_Triggered", false]) exitWith {};
if (_caller distance _target >= (_target getVariable ["LL_TaskAction_Distance", 0])) exitWith {};
if (!alive _target && {!(_target getVariable ["LL_TaskAction_AllowDead", false])}) exitWith {};
if (alive _target && {_target getVariable ["LL_TaskAction_AllowDead", false]}) exitWith {};

private _handler = _target getVariable ["LL_TaskAction_Handler", {}];
if (_handler isEqualTo {}) exitWith {
    diag_log "LL task action: missing server handler";
};

_target setVariable ["LL_TaskAction_Triggered", true, true];
[_target, _caller] call _handler;
