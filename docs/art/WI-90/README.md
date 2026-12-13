# Village and character art · WI-56 and WI-90–92

## Starting village at 60 m

[13:00](village13.jpg) · [22:00](village22.jpg)

Both frames use the same running village with the HUD hidden, yaw 35° and pitch 50°. The night setup places one resident indoors per inhabited house so the existing lamp system lights the occupied doors. The Godot 4.5.1 Compatibility renderer has no screen-space ambient occlusion.

Basalt edges and grass clumps sit beside the first paths. These are decorative meshes with no collision. Reshaping the ground clears them. Restoring a save recalculates their placement from the current buildings and footprints without repainting worn paths, so individual clumps can move after a reload.

## Character motion

[Pose comparison](moves.jpg) · [Raid and arena](bouts.jpg)

Read the poses from left to right as guard, second strike, hit, dodge and startled. The first row approximates the former poses with the original clips and body offsets. The next two show a villager and a champion. The small group below repeats the comparison at distance. All three rigs, including the dread champion, have the same five clips. Only guard loops. Fright uses the new reaction outside combat when the hands are free.

The second sheet uses the raid and arena test scenes. Each pair of rows shows 14 m and 60 m perspective views. The four columns sample the four combat clips on one actor while the other holds guard. These are staged poses for judging silhouettes. Gameplay tests separately exercise the transitions, root motion, raids and bouts. The hit and dodge checks sample the Spine and Pelvis where the clip takes over, retaining the root checks for procedural motion.

## Materials and deliveries

[Seven props](props.jpg) · [Carriers](carry.jpg) · [Site progression](pile.jpg)

The carrier sheet pairs each placeholder with its replacement in the carry cycle. Read wood, stone and food across, first by day and then at night. The site columns show one third, two thirds and full deliveries with the original blocks below. Each course adds geometry without scaling earlier courses. The isolated sheets use orthographic framing scaled for 14 m and 60 m.

| Asset | Triangles | Detail |
|---|---:|---|
| Carried wood | 280 | Five logs and two sets of lashings |
| Carried stone | 288 | Three blocks in a sling |
| Carried food | 356 | Woven basket and produce |
| Site wood | 616 | Four courses on bearers |
| Site stone | 1,048 | Four courses and rubble |
| Path edge | 288 | Low basalt stones |
| Yard clump | 336 | Leaves and flat stones |

Keep the three shared 1024² yard maps with the models. The atlas combines bark, end grain, cut stone and woven fibre. Its normal and occlusion channels come from procedural surface relief. The models use vertex colour for the darker basalt, leaves and produce.

## Recheck in Godot

```sh
godot --headless --import
for suite in yard_art combat_anim construction village_look war pit_arena art_delivery save.gd villager_fixes villagers
do
    TEST_ONLY="test_$suite" godot --headless -s tests/run_tests.gd || exit 1
done
```
