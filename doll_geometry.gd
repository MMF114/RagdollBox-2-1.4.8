
















class_name DollGeometry

const PARTS =  {
	"pelvis": {
		"bone": "mixamorig_Hips", 
		"size": Vector3(0.34, 0.18, 0.22), 
		"rest_center": Vector3(0.0, 0.89, 0.0), 
		"bone_offset": Vector3(0.0, -0.0344, -0.0044), 
		"bone_basis": Quaternion(0.0, 0.0, 0.0, 1.0), 
		"voxels": Vector3i(5, 3, 4), 
		"material": "pants", 
	}, 
	"waist": {
		"bone": "mixamorig_Spine", 
		"size": Vector3(0.32, 0.16, 0.2), 
		"rest_center": Vector3(0.0, 1.06, 0.0), 
		"bone_offset": Vector3(0.0, 0.0102, -0.0034), 
		"bone_basis": Quaternion(0.003601, 0.0, 0.0, 0.999994), 
		"voxels": Vector3i(5, 3, 3), 
		"material": "shirt", 
	}, 
	"chestL": {
		"bone": "mixamorig_Spine1", 
		"size": Vector3(0.38, 0.2, 0.22), 
		"rest_center": Vector3(0.0, 1.24, 0.0), 
		"bone_offset": Vector3(0.0, 0.0438, -0.0021), 
		"bone_basis": Quaternion(0.003601, 0.0, 0.0, 0.999994), 
		"voxels": Vector3i(6, 3, 4), 
		"material": "shirt", 
	}, 
	"chestU": {
		"bone": "mixamorig_Spine2", 
		"size": Vector3(0.42, 0.24, 0.24), 
		"rest_center": Vector3(0.0, 1.46, 0.0), 
		"bone_offset": Vector3(0.0, 0.0966, -0.0005), 
		"bone_basis": Quaternion(0.003601, 0.0, 0.0, 0.999994), 
		"voxels": Vector3i(6, 4, 4), 
		"material": "shirt", 
	}, 
	"neck": {
		"bone": "mixamorig_Neck", 
		"size": Vector3(0.14, 0.1, 0.14), 
		"rest_center": Vector3(0.0, 1.63, 0.0), 
		"bone_offset": Vector3(0.0, 0.0784, 0.0001), 
		"bone_basis": Quaternion(0.0, 0.0, 0.0, 1.0), 
		"voxels": Vector3i(2, 2, 2), 
		"material": "skin", 
	}, 
	"head": {
		"bone": "mixamorig_Head", 
		"size": Vector3(0.28, 0.28, 0.28), 
		"rest_center": Vector3(0.0, 1.82, 0.0), 
		"bone_offset": Vector3(0.0, 0.1208, -0.0007), 
		"bone_basis": Quaternion(0.0, 0.0, 0.0, 1.0), 
		"voxels": Vector3i(5, 5, 5), 
		"material": "skin", 
	}, 
	"uarmL": {
		"bone": "mixamorig_RightArm", 
		"size": Vector3(0.12, 0.3, 0.12), 
		"rest_center": Vector3(-0.27, 1.38, 0.0), 
		"bone_offset": Vector3(0.0107, 0.0874, -0.0384), 
		"bone_basis": Quaternion(0.668278, -0.074879, 0.731368, -0.113572), 
		"voxels": Vector3i(2, 5, 2), 
		"material": "shirtD", 
	}, 
	"farmL": {
		"bone": "mixamorig_RightForeArm", 
		"size": Vector3(0.11, 0.28, 0.11), 
		"rest_center": Vector3(-0.27, 1.09, 0.0), 
		"bone_offset": Vector3(0.0004, 0.1395, 0.0001), 
		"bone_basis": Quaternion(0.671398, 0.002942, 0.74109, 0.001192), 
		"voxels": Vector3i(2, 4, 2), 
		"material": "skin", 
	}, 
	"handL": {
		"bone": "mixamorig_RightHand", 
		"size": Vector3(0.1, 0.14, 0.08), 
		"rest_center": Vector3(-0.27, 0.88, 0.0), 
		"bone_offset": Vector3(0.0014, 0.0674, -0.0063), 
		"bone_basis": Quaternion(0.670566, 0.024175, 0.740654, 0.034459), 
		"voxels": Vector3i(2, 2, 2), 
		"material": "glove", 
	}, 
	"uarmR": {
		"bone": "mixamorig_LeftArm", 
		"size": Vector3(0.12, 0.3, 0.12), 
		"rest_center": Vector3(0.27, 1.38, 0.0), 
		"bone_offset": Vector3(0.0068, 0.0872, -0.0389), 
		"bone_basis": Quaternion(0.725687, 0.112893, -0.674445, -0.075882), 
		"voxels": Vector3i(2, 5, 2), 
		"material": "shirtD", 
	}, 
	"farmR": {
		"bone": "mixamorig_LeftForeArm", 
		"size": Vector3(0.11, 0.28, 0.11), 
		"rest_center": Vector3(0.27, 1.09, 0.0), 
		"bone_offset": Vector3(-0.0016, 0.1395, -0.0001), 
		"bone_basis": Quaternion(0.735963, -0.004063, -0.67701, -0.000193), 
		"voxels": Vector3i(2, 4, 2), 
		"material": "skin", 
	}, 
	"handR": {
		"bone": "mixamorig_LeftHand", 
		"size": Vector3(0.1, 0.14, 0.08), 
		"rest_center": Vector3(0.27, 0.88, 0.0), 
		"bone_offset": Vector3(-0.0004, 0.0673, -0.0069), 
		"bone_basis": Quaternion(0.735272, -0.032159, -0.676253, 0.031974), 
		"voxels": Vector3i(2, 2, 2), 
		"material": "glove", 
	}, 
	"thighL": {
		"bone": "mixamorig_RightUpLeg", 
		"size": Vector3(0.15, 0.36, 0.15), 
		"rest_center": Vector3(-0.1, 0.62, 0.0), 
		"bone_offset": Vector3(0.0015, 0.2348, 0.0005), 
		"bone_basis": Quaternion(6e-06, -0.000729, 0.99997, -0.007647), 
		"voxels": Vector3i(3, 5, 3), 
		"material": "pants", 
	}, 
	"shinL": {
		"bone": "mixamorig_RightLeg", 
		"size": Vector3(0.13, 0.34, 0.13), 
		"rest_center": Vector3(-0.1, 0.27, 0.0), 
		"bone_offset": Vector3(0.0021, 0.1638, 0.0031), 
		"bone_basis": Quaternion(6.1e-05, -0.007328, 0.999919, 0.010441), 
		"voxels": Vector3i(2, 5, 2), 
		"material": "pants", 
	}, 
	"footL": {
		"bone": "mixamorig_RightFoot", 
		"size": Vector3(0.13, 0.1, 0.26), 
		"rest_center": Vector3(-0.1, 0.05, 0.04), 
		"bone_offset": Vector3(-0.0085, 0.0613, -0.0047), 
		"bone_basis": Quaternion(-0.148956, 0.431464, 0.887449, -0.06391), 
		"voxels": Vector3i(2, 2, 4), 
		"material": "shoe", 
	}, 
	"thighR": {
		"bone": "mixamorig_LeftUpLeg", 
		"size": Vector3(0.15, 0.36, 0.15), 
		"rest_center": Vector3(0.1, 0.62, 0.0), 
		"bone_offset": Vector3(-0.0015, 0.2348, 0.0007), 
		"bone_basis": Quaternion(9e-06, 0.001211, 0.99997, 0.007647), 
		"voxels": Vector3i(3, 5, 3), 
		"material": "pants", 
	}, 
	"shinR": {
		"bone": "mixamorig_LeftLeg", 
		"size": Vector3(0.13, 0.34, 0.13), 
		"rest_center": Vector3(0.1, 0.27, 0.0), 
		"bone_offset": Vector3(-0.0021, 0.1628, 0.0182), 
		"bone_basis": Quaternion(-0.000598, -0.054831, 0.998441, -0.010427), 
		"voxels": Vector3i(2, 5, 2), 
		"material": "pants", 
	}, 
	"footR": {
		"bone": "mixamorig_LeftFoot", 
		"size": Vector3(0.13, 0.1, 0.26), 
		"rest_center": Vector3(0.1, 0.05, 0.04), 
		"bone_offset": Vector3(0.0132, 0.0874, 0.0054), 
		"bone_basis": Quaternion(0.103389, 0.482764, 0.867486, 0.060977), 
		"voxels": Vector3i(2, 2, 4), 
		"material": "shoe", 
	}, 
}


static func names() -> Array:
	return PARTS.keys()
