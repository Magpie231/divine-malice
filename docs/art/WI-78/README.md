# WI-78 · God hand surface review

The new hand uses the existing mesh and all four clips. The old projection stretched a single wrinkle across several fingers. The replacement uses object-space skin detail on a new padded unwrap, with raised branching veins, folds centred at the joints and glossier oxblood claws. Occlusion was traced against the game mesh. This is a fresh surface built without the original sculpt.

## Detail

The previous hand is on the left and the new surface on the right. Both use the same lighting and camera for each pose.

![Relaxed and gripping comparisons](hand.jpg)

## Cursor size

Each group shows the procedural placeholder, previous hand and new hand from left to right. Crops use a 55° vertical field of view, 50° downward angle, 3-unit hover height and the game's distance-based scale. The cursor stays roughly the same size at all three distances.

![Three distances under warm and cool lights](distance.png)

## Gesture samples

![Curl, flick, point and slap](gestures.jpg)

Rendered separately in Godot 4.7.2 Compatibility with test lights. The rig, joint weights, triangle positions, vertex normals and animation samples match the previous file. The new maps import losslessly with mipmaps enabled. Inspect [colour](../../../assets/models/materials/deity_hand_albedo.png), [normal](../../../assets/models/materials/deity_hand_normal.png) and [ORM](../../../assets/models/materials/deity_hand_orm.png) at 2048².

Full island lighting, continuous playback and project tests remain to be checked. The old external maps remain in the repository pending cleanup.
