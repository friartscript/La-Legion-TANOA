if (!isServer) exitWith {};
if (missionNamespace getVariable ["LL_PersianVoiceManagerRunning", false]) exitWith {};
missionNamespace setVariable ["LL_PersianVoiceManagerRunning", true];

private _validSpeakers = ["Male01PER", "Male02PER", "Male03PER"];

private _fn_enforceVoices = {
    params ["_speakers"];

    {
        private _unit = _x;
        private _isCivilian = side _unit == civilian || { side group _unit == civilian };
        private _isEnemy = side _unit == east || { side group _unit == east } || { _unit getVariable ["LL_isEnemy", false] };

        private _identity = _unit getVariable ["LL_Identity", []];
        if (_identity isNotEqualTo [] && { !_isEnemy }) then {
            private _french = switch (_identity param [1, "White"]) do {
                case "White": { "Male01FRE" };
                case "Black": { "Male02FRE" };
                default { "Male03FRE" };
            };
            if (alive _unit && { speaker _unit != _french }) then {
                [_unit, _french] remoteExecCall ["setSpeaker", 0];
            };
        } else {
        if (alive _unit && { _unit isKindOf "Man" } && { !isPlayer _unit } && { _isCivilian || _isEnemy }) then {
            private _speaker = _unit getVariable ["LL_PersianSpeaker", ""];
            if !(_speaker in _speakers) then {
                _speaker = if ((speaker _unit) in _speakers) then { speaker _unit } else { selectRandom _speakers };
                _unit setVariable ["LL_PersianSpeaker", _speaker, true];
                _unit setVariable ["LL_PersianSpeakerSynced", false];
            };

            if (local _unit && { speaker _unit != _speaker }) then {
                _unit setSpeaker _speaker;
                _unit setPitch 1.0;
            };

            if !(_unit getVariable ["LL_PersianSpeakerSynced", false]) then {
                [_unit, _speaker] remoteExecCall ["LL_fnc_applyPersianVoice", 0, _unit];
                _unit setVariable ["LL_PersianSpeakerSynced", true];
            };
        };
        };
    } forEach allUnits;
};

[_validSpeakers] call _fn_enforceVoices;

while { true } do {
    sleep 10;
    [_validSpeakers] call _fn_enforceVoices;
};
