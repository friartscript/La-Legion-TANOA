params [
    ["_unit", objNull, [objNull]],
    ["_speaker", "", [""]]
];

if (isNull _unit || { !alive _unit } || { !(_speaker in ["Male01PER", "Male02PER", "Male03PER"]) }) exitWith {};

_unit setSpeaker _speaker;
_unit setPitch 1.0;
