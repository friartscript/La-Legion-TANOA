if (!isServer) exitWith {};

params [["_vehTarget", objNull, [objNull]]];

private _veh = if (!isNull _vehTarget) then { _vehTarget } else { missionNamespace getVariable ["vehicule_team", objNull] };
if (isNull _veh) exitWith {};

clearWeaponCargoGlobal _veh;
clearMagazineCargoGlobal _veh;
clearItemCargoGlobal _veh;
clearBackpackCargoGlobal _veh;

private _weaponsMap = createHashMap;
private _magsAdded = createHashMap;

private _units = [];
if (!isNull player) then {
    { _units pushBackUnique _x; } forEach (units group player);
};
{ _units pushBackUnique _x; } forEach (playableUnits + switchableUnits);
{ _units pushBackUnique _x; } forEach allPlayers;
for "_i" from 0 to 6 do {
    private _u = missionNamespace getVariable [format ["player_%1", _i], objNull];
    if (!isNull _u) then { _units pushBackUnique _u; };
};
_units = _units select { !isNull _x && { alive _x } && { side _x != civilian } && { !(_x getVariable ["not_Random", false]) } };

{
    private _weaponsToCheck = [];
    if (primaryWeapon _x != "") then { _weaponsToCheck pushBack [primaryWeapon _x, primaryWeaponMagazine _x]; };
    if (secondaryWeapon _x != "") then { _weaponsToCheck pushBack [secondaryWeapon _x, secondaryWeaponMagazine _x]; };
    if (handgunWeapon _x != "") then { _weaponsToCheck pushBack [handgunWeapon _x, handgunMagazine _x]; };

    {
        _x params ["_w", "_mArray"];
        if (!(_w in _weaponsMap)) then {
            private _mag = "";
            if (count _mArray > 0) then {
                _mag = _mArray select 0;
            } else {
                private _c2 = [_w] call BIS_fnc_compatibleMagazines;
                if (count _c2 > 0) then { _mag = _c2 select 0; };
            };
            if (_mag != "") then {
                _weaponsMap set [_w, _mag];
            };
        };
    } forEach _weaponsToCheck;
} forEach _units;

{
    private _weapon = _x;
    private _mag = _y;
    _veh addWeaponCargoGlobal [_weapon, 1];
    _veh addMagazineCargoGlobal [_mag, 10];
    _magsAdded set [_mag, true];
} forEach _weaponsMap;

{
    _x params ["_magClass", "_qty"];
    if (!(_magClass in _magsAdded) && { isClass (configFile >> "CfgMagazines" >> _magClass) }) then {
        _veh addMagazineCargoGlobal [_magClass, _qty];
        _magsAdded set [_magClass, true];
    };
} forEach [
    ["OFrP_HK_30Rnd_556x45", 16],
    ["OFrP_25Rnd_556x45", 12],
    ["OFrP_HK417_20Rnd_762x51", 10],
    ["OFrP_Minimi_200Rnd_556x45", 6],
    ["OFrP_1Rnd_84_AT4CS", 4],
    ["OFrP_17Rnd_9x19_Glock17", 6],
    ["30Rnd_556x45_Stanag", 8],
    ["1Rnd_HE_Grenade_shell", 8],
    ["1Rnd_Smoke_Grenade_shell", 6],
    ["Laserbatteries", 2]
];

private _nvgClass = "NVGoggles_tna_F";
if (!isClass (configFile >> "CfgWeapons" >> _nvgClass)) then { _nvgClass = "NVGogglesB_blk_F"; };
if (!isClass (configFile >> "CfgWeapons" >> _nvgClass)) then { _nvgClass = "NVGoggles"; };
_veh addItemCargoGlobal [_nvgClass, 6];
if (isClass (configFile >> "CfgWeapons" >> "OFrP_Item_Lucie")) then {
    _veh addItemCargoGlobal ["OFrP_Item_Lucie", 4];
};

_veh addItemCargoGlobal ["ToolKit", 1];
_veh addWeaponCargoGlobal ["Rangefinder", 2];

if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then {
    _veh addItemCargoGlobal ["ACE_fieldDressing", 24];
    _veh addItemCargoGlobal ["ACE_elasticBandage", 16];
    _veh addItemCargoGlobal ["ACE_packingBandage", 12];
    _veh addItemCargoGlobal ["ACE_tourniquet", 8];
    _veh addItemCargoGlobal ["ACE_morphine", 8];
    _veh addItemCargoGlobal ["ACE_epinephrine", 8];
    _veh addItemCargoGlobal ["ACE_splint", 6];
    _veh addItemCargoGlobal ["ACE_bloodIV_500", 6];
} else {
    _veh addItemCargoGlobal ["FirstAidKit", 16];
    _veh addItemCargoGlobal ["Medikit", 1];
};

_veh addMagazineCargoGlobal ["HandGrenade", 8];
_veh addMagazineCargoGlobal ["SmokeShell", 8];
_veh addMagazineCargoGlobal ["SmokeShellGreen", 4];
_veh addMagazineCargoGlobal ["DemoCharge_Remote_Mag", 4];
