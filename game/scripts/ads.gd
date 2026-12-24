# The only place the game talks to AdMob. IDs live in ads.cfg.
extends Node

signal banner_changed(loaded: bool)

const CONFIG_PATH := "res://ads.cfg"

var _ids := {}
var _rewarded: RewardedAd
var _interstitial: InterstitialAd
var _banner: AdView
var _banner_wanted := false
var _started := false
# set when the player has paid to remove ads
var disabled := false

# Desktop and tests have no AdMob; debug builds there grant the reward so the flow can be played.
func _has_sdk() -> bool:
	return Engine.has_singleton("PoingGodotAdMobRewardedAd")

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		push_error("ads.cfg is missing; ads are off")
		return
	for key in cfg.get_section_keys("android"):
		_ids[key] = cfg.get_value("android", key)
	if _has_sdk() and not disabled:
		_ask_consent()

# Europe and the UK require consent before ads are requested.
func _ask_consent() -> void:
	UserMessagingPlatform.consent_information.update(
		ConsentRequestParameters.new(),
		func() -> void:
			if UserMessagingPlatform.consent_information.get_is_consent_form_available():
				UserMessagingPlatform.load_consent_form(_show_consent, func(_error: FormError) -> void: _start())
			else:
				_start(),
		func(_error: FormError) -> void: _start())

func _show_consent(form: ConsentForm) -> void:
	var required := UserMessagingPlatform.consent_information.ConsentStatus.REQUIRED
	if UserMessagingPlatform.consent_information.get_consent_status() == required:
		form.show(func(_error: FormError) -> void: _start())
	else:
		_start()

func _start() -> void:
	MobileAds.initialize()
	_started = true
	_load_rewarded()
	_load_interstitial()
	if _banner_wanted:
		show_banner()

func _load_rewarded() -> void:
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void: _rewarded = ad
	RewardedAdLoader.new().load(_ids["rewarded"], AdRequest.new(), callback)

func _load_interstitial() -> void:
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void: _interstitial = ad
	InterstitialAdLoader.new().load(_ids["interstitial"], AdRequest.new(), callback)

# Where consent was asked, players must be able to change it later.
func privacy_choice_offered() -> bool:
	return _has_sdk() and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== UserMessagingPlatform.consent_information.PrivacyOptionsRequirementStatus.REQUIRED

func show_privacy_choices() -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void: pass)

func rewarded_ready() -> bool:
	# a failed load (no network) is retried the next time an ad is wanted
	if _started and _rewarded == null:
		_load_rewarded()
	return _rewarded != null if _has_sdk() else OS.is_debug_build()

# on_done(earned) runs once, after the ad closes.
func show_rewarded(on_done: Callable) -> void:
	if not _has_sdk():
		on_done.call(OS.is_debug_build())
		return
	if _rewarded == null:
		on_done.call(false)
		return
	var ad := _rewarded
	_rewarded = null
	var earned := [false]
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void: earned[0] = true
	var close := func() -> void:
		ad.destroy()
		_load_rewarded()
		on_done.call(earned[0])
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = close
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void: close.call()
	ad.show(listener)

func show_interstitial(on_done: Callable) -> void:
	if _interstitial == null:
		if _has_sdk():
			_load_interstitial()
		on_done.call()
		return
	var ad := _interstitial
	_interstitial = null
	var close := func() -> void:
		ad.destroy()
		_load_interstitial()
		on_done.call()
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = close
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void: close.call()
	ad.show()

func disable() -> void:
	disabled = true
	hide_banner()

func show_banner() -> void:
	if disabled:
		return
	_banner_wanted = true
	if not _started:
		return
	if _banner == null:
		_banner = AdView.new(_ids["banner"], AdSize.BANNER, AdPosition.BOTTOM)
		_banner.ad_listener.on_ad_loaded = func() -> void:
			if _banner_wanted:
				banner_changed.emit(true)
			else:
				_banner.hide()
		_banner.load_ad(AdRequest.new())
	else:
		_banner.show()

func hide_banner() -> void:
	_banner_wanted = false
	if _banner:
		_banner.hide()
