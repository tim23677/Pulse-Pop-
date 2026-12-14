class_name Services
extends RefCounted
## The ad and purchase services the UI talks to. Both start with providers that do nothing: a publisher plugs in
## SDK adapters here. Tests swap in the test providers.

static var ads := AdService.new()
static var analytics := Analytics.new()
static var purchases := PurchaseService.new()
static var native := NativeBridge.new()
static var crashes := CrashLog.new()
