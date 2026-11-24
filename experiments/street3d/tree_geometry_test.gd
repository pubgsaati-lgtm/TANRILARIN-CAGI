extends SceneTree
func _initialize():
 var tree=preload("village_trees.gd")
 var errors=0
 for end in [Vector3(2,3,1),Vector3(-3,1,2),Vector3(0,4,0),Vector3(2,-1,3)]:
  var start=Vector3(5,2,-7)
  var parts=[]
  tree.branch(parts,start,start+end,.06,Color.WHITE)
  var transform: Transform3D=parts[0][0]
  if (transform*Vector3(0,-.5,0)).distance_to(start)>.0001 or (transform*Vector3(0,.5,0)).distance_to(start+end)>.0001:
   push_error("Branch endpoints drift after rotation: "+str(end))
   errors+=1
  if absf(transform.basis.x.length()-.06)>.0001 or absf(transform.basis.z.length()-.06)>.0001:
   push_error("Branch radius stretches vertically: "+str(end))
   errors+=1
 print("TREE GEOMETRY: ",errors," failures")
 quit(0 if errors==0 else 1)
