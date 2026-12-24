# The only place the game talks to Google Play Billing. Vehicles are one-time, non-consumable products.
extends Node

signal bought(product_id: String)
signal prices_changed

const Vehicles := preload("res://scripts/vehicles.gd")

var prices := {}
var _client := BillingClient.new()

func _ready() -> void:
	add_child(_client)
	_client.connected.connect(_on_connected)
	_client.query_product_details_response.connect(_on_details)
	_client.query_purchases_response.connect(_on_purchases)
	_client.on_purchase_updated.connect(_on_purchases)
	_client.start_connection()

func _on_connected() -> void:
	var ids := PackedStringArray()
	for stats: Dictionary in Vehicles.ALL.values():
		if stats["product"]:
			ids.append(stats["product"])
	_client.query_product_details(ids, BillingClient.ProductType.INAPP)
	# gives back what was bought before, after a reinstall
	_client.query_purchases(BillingClient.ProductType.INAPP)

func _on_details(response: Dictionary) -> void:
	for details: Dictionary in response.get("product_details", []):
		var offers: Array = details.get("one_time_purchase_offer_details_list", [])
		if not offers.is_empty():
			prices[details["product_id"]] = offers[0]["formatted_price"]
	prices_changed.emit()

# shortcut: purchases are trusted on the device with no server check; verify on a server if cheating costs money.
func _on_purchases(response: Dictionary) -> void:
	if response.get("response_code") != BillingClient.BillingResponseCode.OK:
		return
	for purchase: Dictionary in response.get("purchases", []):
		# a pending payment (cash, slow bank) grants nothing yet
		if purchase.get("purchase_state") != BillingClient.PurchaseState.PURCHASED:
			continue
		for id: String in purchase.get("product_ids", []):
			bought.emit(id)
		# Play refunds purchases that are not acknowledged within three days
		if not purchase.get("is_acknowledged", false):
			_client.acknowledge_purchase(purchase["purchase_token"])

func buy(product_id: String) -> void:
	if prices.has(product_id):
		_client.purchase(product_id)
