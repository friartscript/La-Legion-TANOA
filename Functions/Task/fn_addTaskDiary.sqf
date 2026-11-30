params [
    ["_titleKey", "", [""]],
    ["_textKey", "", [""]]
];

if (_titleKey == "" || _textKey == "") exitWith {};

[[_titleKey, _textKey], {
    params ["_tk", "_dk"];
    if (!hasInterface) exitWith {};
    [_tk, _dk] spawn {
        params ["_tk", "_dk"];
        waitUntil { sleep 0.2; !isNull player };
        private _title = localize _tk;
        if (_title == "") then { _title = _tk; };
        private _desc = localize _dk;
        if (_desc == "") then { _desc = _dk; };
        private _squad = if (!isNull (group player)) then { units group player } else { [player] };
        {
            if (!isNull _x && { !(_x getVariable [("LL_diary_" + _tk), false]) }) then {
                _x setVariable [("LL_diary_" + _tk), true];
                _x createDiaryRecord ["diary", [_title, _desc]];
            };
        } forEach _squad;
    };
}] remoteExec ["call", 0, true];
