# Blender glossary

Plain words for the Blender terms Blendini uses, alphabetical, one line each. Blendini adds a term the first time it
comes up.

- **apply**: bake a modifier into the real mesh, so it stops being adjustable.
- **bmesh**: Blender's Python toolkit for editing a mesh's faces, edges and vertices directly.
- **bpy**: Blender's Python API; every build script talks to Blender through it.
- **edge**: a straight line between two vertices.
- **empty**: an object with no mesh, just a position, turn and size; a marker code looks up (here `Collider_*`).
- **face**: a flat polygon bounded by edges; what light falls on.
- **flat shading**: each face lit as one flat colour, so facets show.
- **glTF / .glb**: the model file format the game loads; `.glb` is the single-file binary flavour.
- **headless / background mode**: Blender or Godot running with no window, driven by a script.
- **loft**: building a shape by joining rings of points stacked one above another with faces, like stacking outlines.
- **material slot**: a named colour assigned to some faces of a mesh.
- **mesh**: a shape made of vertices, edges and faces.
- **modifier**: a non-destructive operation stacked on a mesh (Solidify, Boolean, Array).
- **n-gon**: a face with more than four corners; flat ones are fine, and the export cuts every face into triangles.
- **normal**: the direction a face points; it decides lighting and which side is "out".
- **origin**: the model's own (0, 0, 0), the point Godot places when it puts the model somewhere.
- **orthographic camera**: a camera with no perspective: far things are drawn as big as near ones, like a plan.
- **triangulate**: cut faces into triangles; game engines only draw triangles, so a four-cornered face that isn't flat becomes two facets.
- **vertex**: a single point in space; meshes are built from them.
- **vertex colour**: a colour stored on each corner of each face; here it carries masks a shader reads.
- **z-fighting**: two faces in the same place flicker as the renderer can't tell which is in front; fixed by moving one a little.
