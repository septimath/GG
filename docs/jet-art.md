# Display jet exterior

An original unarmed arcade airframe, visually inspired by the twin-tail silhouette seen in the [Anton Bannikov airshow photo](https://commons.wikimedia.org/wiki/File:Sukhoi_Su-27_(Su-27S),_Russia_-_Air_Force_AN1986043.jpg). The images are visual references only: no external meshes, image pixels, logos, camouflage textures or real dimensions are imported. In-game art is stylised, not a full-scale reconstruction. There is no combat gear.

- A smoothly shaded 28-sided, multi-station fuselage now widens into curved swept wings. Wing sections model actual thickness in the **render mesh** and taper around the tips instead of intersecting flat slabs.
- The canopy has a continuous curved reflection, a separate gasket/bow, and its own glass shading in the airframe material. Paint, metal trim, tyres, and lights share that shader; paint has distance-antialiased panel joins with no texture fetch.
- Squared inlet shapes transition into deeply separated rounded nacelles and concentric rear rims. The twin canted fins, rudder lines and movable tail surfaces read independently from the back.
- Bevelled tyres, hubs, spoke detail, paired nose wheels, struts, and painted inner doors replace the basic gear silhouettes. Gear contact remains at local Y = -1.56; thruster effect anchors are unchanged. Controls, accelerator, boost rate and vehicle collisions are unchanged.

A stripped-down visual harness loaded production scripts/materials in Godot 4.8, exported both revisions to Web and rendered at 1200 × 700 in Chromium/SwiftShader from matching front, rear, side and top cameras, plus boost active from behind. Headless assertions checked gear clearance, animated tail surfaces, boost enable/disable and the single-surface mesh layout. Visible geometry is 9,040 triangles in two meshes versus 3,208 previously, plus the unchanged separate effect when boosted. No FPS improvement is claimed by this test.

## Airshow finish and silhouette pass

The second exterior pass keeps the game's nose-to-tail dimensions, landing stance, and two render batches. It tapers the nose, raises the teardrop canopy, adds aft canopy framing and side vents, and softens the swept wing cross-section with continuous normals. The dark blue, warm white, and red airshow paint has a diagonal wing sweep independent of mesh triangulation, with separate leading-edge metal and low-contrast skin seams. It is an original scheme, not a copied team paint job. The existing pitch animation, wheel stance and two boost-effect origins are unchanged.

Matched Godot 4.8 Web captures used 1000 × 580 Chromium WebGL from fixed front, rear, side, and top cameras, with a separate active-boost rear view. The model is 9,072 visible triangles, up 32 from the immediate baseline; the unchanged boost effect is separate. Headless tests confirmed the same rest contact height of -1.56 and exercised pitch animation and booster activation. These isolated renders do not measure normal-machine FPS or live Pages behavior.
