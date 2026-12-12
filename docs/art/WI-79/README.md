# WI-79 · Tenement

The first row shows one, three and five storeys. The second shows a fourth floor under construction, the lamps at night and the back of the block.

![Six tenement views in Godot](tenement.jpg)

## Comparison

The procedural building is on the left and the new model is on the right. Both use the same camera, ground and lighting in Godot 4.5.1 Compatibility.

![Day and night comparison](comparison.jpg)

## Build menu

![Three-storey tenement](../../../assets/ui/buildings/tenement.png)

The opaque 512 × 384 portrait uses the same model. All five floors together with the roof and plinth use 16,080 triangles. The new joinery maps are 2048 × 2048.

## Integration checks

The existing tenement script controls the five floor nodes, roof and lights. The render check exercised all five heights, a fractional floor and a return to the ground floor. It found all 40 window cards and the Smoke marker inside the roof. The art, tenement and UI suites passed all 17 tests in Godot 4.5.1.
