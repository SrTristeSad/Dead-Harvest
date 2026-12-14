# Original freshwater fish assets

The selected models from the supplied **Cute Fish Pack - Feb 2020**, by Quaternius, are Koi, Tetra, ArmoredCatfish, Goldfish, Betta and FlowerHorn. The archive's License.txt declares CC0 1.0. Use the original animated FBX files with these exact names under this directory, and retain License.txt. Do not include the marine species, preview art, lures or docks here.

The supplied files contain Swimming_Normal, Swimming_Fast and Swimming_Impulse clips. The game prefers the normal swim loop, including namespaced imported names. The source OBJ reference has its eyes toward +Z, so the named models receive a half-turn to match the -Z movement convention. Confirm the final FBX import orientation and rig in Godot. Legacy Fish_01 through Fish_08 GLB/GLTF/FBX names are still supported.

The original binary models are not included in this commit: install the separately prepared assets/fish archive in the project root. Do not substitute generated placeholder fish. Gameplay continues without optional visual assets.

The population preserves the original deterministic anchors, slot IDs, saved phases and 240-second replenishment. River fish follow elongated local patrols; lake fish use smaller loops. Routes are checked against the terrain before use and reduced near shallow banks. Catfish stay closer to the bottom and other fish swim at different depths. Cast toward open water from shore. Existing catch times, stock and inventory rules are unchanged.

River tetra slots may form pairs on a shared checked route. A pair consumes two existing population slots; its second fish moves from its original independent anchor to the school route. If the route cannot accommodate a safe separation, both retain their original individual routes. Swimmers or wading players may startle fish, which accelerate or reverse within their checked patrol and calm down after leaving the threat range. A dry-bank player does not trigger this reaction. The alert is temporary; existing version-1 saves still store the slot ID, cooldown and phase, including the phase of a caught school leader until its remaining companion is caught.
