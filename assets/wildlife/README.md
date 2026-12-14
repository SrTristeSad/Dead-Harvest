# Wildlife assets

Use the original CC0 Quaternius Ultimate Animated Animals (July 2021) glTF files in assets/wildlife/. Keep License.txt in the same directory. The game intentionally skips an animal when its model is absent. Required names: Deer.gltf, Stag.gltf, Wolf.gltf, Fox.gltf, Cow.gltf, Bull.gltf, Horse.gltf, Horse_White.gltf, Donkey.gltf, Alpaca.gltf, Husky.gltf, ShibaInu.gltf.

Import with the Godot editor before running. Original animations: Idle, Walk, Gallop, Death, Attack (canids) or Attack_Headbutt (other quadrupeds). Infected variants share models and receive duplicated tinted materials. A calf uses a smaller cow model, not a separate mesh. Population is offline. Saves store individual fauna and remaining carcass resources. Missing models preserve their records for the next load; no placeholders are generated. Infected animals attack healthy fauna, and surviving bites incubate for 35 seconds. Wolves hunt deer, alpacas and calves, resting after a kill. Breeding remains separate work.

Manual check: launch a new world, approach a normal cow with its calf, compare its response to an infected cow, attack an animal and observe its death pose. Check collisions, animation orientation, and scale. No placeholder animals are generated when assets are absent.
