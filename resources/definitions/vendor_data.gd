class_name VendorData
extends GameDefinition
## A vendor's stock: a list of fixed unit bundles. Stock is unlimited; what a
## player can trade for is limited only by Provisions and the population cap.

@export var offers: Array[VendorOffer] = []
