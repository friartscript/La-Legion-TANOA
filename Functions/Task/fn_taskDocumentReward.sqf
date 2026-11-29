if (!hasInterface || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};

params [["_caller", objNull, [objNull]]];
if (isNull _caller || {!local _caller}) exitWith {};

private _docClass = "";
{
    if (isClass (configFile >> "CfgWeapons" >> _x)) exitWith { _docClass = _x; };
} forEach ["Files_F", "Document_01_F", "Item_File1"];
if (_docClass != "" && {_caller canAdd _docClass}) then {
    _caller addItem _docClass;
};
systemChat (localize "STR_LL_Task_01_Retrieved");
