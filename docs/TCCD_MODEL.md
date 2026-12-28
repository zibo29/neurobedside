# Anatomical model of the TCCD map (builds 41–44)

The 2D maps and the 3D view come from one model, so arteries, colours and depths match.

## Source and licence
- **BodyParts3D 4.0**, © The Database Center for Life Science, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  Mitsuhashi N, Fujieda K, Tamura T, Kawamoto S, Takagi T, Okubo K. BodyParts3D: 3D structure database for anatomical concepts.
  Nucleic Acids Res. 2009;37(Database issue):D782-D785. doi 10.1093/nar/gkn613.
- Taken from the npm package `@dagno/anatomy-model` 0.1.2, as prepared by Human Atlas and Dagno (metres, Y up, simplified meshes).
- The licence asks for credit, a link to the licence and a list of changes. The app shows them in the guide of the map and in the
  bibliography (`TCCDReferences.mitsuhashi2009`). A test checks that the credit is there. Do not remove it.

## Changes made for this app
- Only the head and neck parts needed were kept, simplified, moved to an origin on the midline at the level of the circle of Willis.
- Left arteries, eye and hemisphere are the right ones mirrored.
- Arteries cut into the segments used in the app and coloured by the normal flow of each window.
- **Ophthalmic artery redrawn**: in the source it does not cross the optic nerve. It now starts below and lateral to the nerve and
  crosses above it (Erdogmus and Govsa 2007, doi 10.1055/s-2007-985862, abstract read).
- In the orbital map the two limbs of the siphon are drawn side by side on purpose. In the scan plane they overlap.

## 2D
- Ultrasound: the sections of the model turned into a grey-scale picture with speckle, bone shadow and Doppler colours.
  **It is simulated, not a real scan**, and the app says so under the picture.
- Anatomy: the same sections as a drawing.
- The pictures carry the coloured arteries. Names, scales, selection and touch come from `TCCDMapData.swift`, written by the same script.
- Orbital and submandibular pictures are drawn for the right side and mirrored for the left.

## 3D
- SceneKit, offline. `TCCDModel.json`: meshes in 1/100 mm, segment and flow direction of each artery vertex, centre lines.
- In segments with both colours, the colour is computed from the angle between the flow and the beam.
- "As on screen" turns the model to the view of the probe and cuts it at the plane of the scan.

## Checks
- Direction of the flow against the beam, computed from the model, agrees with `TCCD.expectedFlow` in all four windows
  (`testMapDirectionsAgreeWithTheColours`). A2 is almost perpendicular to the beam and V3 is a loop: not checked.
- Up to build 40 the drawn M2 ran forward. The insular branches run backward, as they do now.

## Limits
- One adult male. Variants of the circle of Willis are common and are not shown.
- Probe positions are approximate, chosen on the model. **[app choice]**

## Making the files again
```sh
npm pack @dagno/anatomy-model@0.1.2 && tar xzf dagno-anatomy-model-0.1.2.tgz      # gives the folder "package"
pip install numpy scipy trimesh shapely networkx rtree pillow fast-simplification   # and Playwright for Node, to draw the SVG files
export ANATOMY_MODEL=$PWD/package
python3 tools/tccd/export_map.py      # pictures and TCCDMapData.swift
python3 tools/tccd/export_model.py    # TCCDModel.json
```
