"""Sets up Lamlim's four coin packs (consumable in-app purchases) in App Store Connect.

    ASC_KEY_ID=… ASC_ISSUER_ID=… ASC_PRIVATE_KEY="$(cat AuthKey.p8)" python3 tools/asc_coins_setup.py

For each pack it creates (or finds, so it is safe to run again): the product, its Arabic and English
name and description, availability everywhere, its price (US price, matching prices elsewhere) and a
review screenshot. A product ID can never be used again, even after it is deleted.
The Paid Apps Agreement must be active for purchases to go through.
"""
import hashlib, io, os, sys, time
import jwt, requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "com.ralphgeb.halo"
# product id, reference name, US price, coins, Arabic name, English name
PACKS = [
    ("com.ralphgeb.halo.coins500", "Coins 500", "0.99", 500, "حفنة عملات", "Handful of Coins"),
    ("com.ralphgeb.halo.coins1200", "Coins 1200", "1.99", 1200, "كيس عملات", "Bag of Coins"),
    ("com.ralphgeb.halo.coins3500", "Coins 3500", "4.99", 3500, "صندوق عملات", "Box of Coins"),
    ("com.ralphgeb.halo.coins8000", "Coins 8000", "9.99", 8000, "كنز العملات", "Treasure of Coins"),
]


def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"},
                      os.environ["ASC_PRIVATE_KEY"].strip(), algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"].strip(), "typ": "JWT"})


S = requests.Session()


def call(method, path, body=None, ok=(200, 201, 204)):
    S.headers["Authorization"] = f"Bearer {token()}"
    r = S.request(method, path if path.startswith("http") else API + path, json=body, timeout=60)
    if r.status_code not in ok:
        detail = "; ".join(f"{e.get('title')}: {e.get('detail')}" for e in r.json().get("errors", [])) if r.text else ""
        raise SystemExit(f"{method} {path} -> {r.status_code} {detail}")
    return r.json() if r.text else {}


def pages(path):
    out = []
    while path:
        p = call("GET", path)
        out += p.get("data", [])
        path = p.get("links", {}).get("next")
    return out


def rel(kind, id_):
    return {"data": {"type": kind, "id": id_}}


def screenshot(coins, price):
    from PIL import Image, ImageDraw, ImageFont
    w, h = 1290, 2796
    img = Image.new("RGB", (w, h), (43, 95, 184))
    d = ImageDraw.Draw(img)
    def font(size):
        try:
            return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)
        except OSError:
            return ImageFont.load_default()
    for i in range(5):
        cx, cy = w / 2 + (i - 2) * 120, 1000 - abs(i - 2) * 40
        d.ellipse([cx - 110, cy - 110, cx + 110, cy + 110], fill=(255, 194, 51), outline=(29, 43, 92), width=10)
    y = 1300
    for text, size in [("Lamlim Coin Store", 100), (f"{coins} coins", 90), (price, 80),
                       ("Coins buy boosters and let you", 50), ("keep playing when the tray fills up.", 50)]:
        f = font(size); tw = d.textlength(text, font=f)
        d.text(((w - tw) / 2, y), text, font=f, fill=(255, 255, 255)); y += size + 60
    out = io.BytesIO(); img.save(out, format="PNG"); return out.getvalue()


def main():
    app = call("GET", f"/v1/apps?filter[bundleId]={BUNDLE_ID}")["data"][0]["id"]
    territories = [t["id"] for t in pages("/v1/territories?limit=200")]
    have = {p["attributes"]["productId"]: p["id"] for p in pages(f"/v1/apps/{app}/inAppPurchasesV2?limit=200")}
    for pid, ref, price, coins, ar_name, en_name in PACKS:
        iap = have.get(pid)
        if not iap:
            iap = call("POST", "/v2/inAppPurchases", {"data": {"type": "inAppPurchases",
                "attributes": {"name": ref, "productId": pid, "inAppPurchaseType": "CONSUMABLE", "familySharable": False,
                               "reviewNote": "Coins are spent in the game on boosters (undo, magnet, extra tray space) and to "
                                             "continue when the tray fills up. Open the store from the coin counter at the top."},
                "relationships": {"app": rel("apps", app)}}})["data"]["id"]
            print("Created", pid)
        locs = {l["attributes"]["locale"] for l in pages(f"/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations")}
        for locale, name, desc in [("ar-SA", ar_name, f"{coins} عملة لشراء المساعدات في لملم"),
                                   ("en-US", en_name, f"{coins} coins to spend on boosters in Lamlim")]:
            if locale not in locs:
                call("POST", "/v1/inAppPurchaseLocalizations", {"data": {"type": "inAppPurchaseLocalizations",
                    "attributes": {"locale": locale, "name": name, "description": desc},
                    "relationships": {"inAppPurchaseV2": rel("inAppPurchases", iap)}}})
                print(" name for", locale)
        av = call("GET", f"/v2/inAppPurchases/{iap}/inAppPurchaseAvailability", ok=(200, 404))
        if not av.get("data"):
            call("POST", "/v1/inAppPurchaseAvailabilities", {"data": {"type": "inAppPurchaseAvailabilities",
                "attributes": {"availableInNewTerritories": True},
                "relationships": {"inAppPurchase": rel("inAppPurchases", iap),
                                  "availableTerritories": {"data": [{"type": "territories", "id": t} for t in territories]}}}})
            print(" available in", len(territories), "territories")
        # every pack has an (empty) schedule from the start, so look at its prices, not just the schedule
        prices = call("GET", f"/v1/inAppPurchasePriceSchedules/{iap}/manualPrices", ok=(200, 404))
        if not prices.get("data"):
            points = pages(f"/v2/inAppPurchases/{iap}/pricePoints?filter[territory]=USA&limit=200")
            point = next((p for p in points if p["attributes"]["customerPrice"] == price), None)
            if not point:
                raise SystemExit(f"No ${price} price point")
            call("POST", "/v1/inAppPurchasePriceSchedules", {
                "data": {"type": "inAppPurchasePriceSchedules",
                         "relationships": {"inAppPurchase": rel("inAppPurchases", iap),
                                           "baseTerritory": rel("territories", "USA"),
                                           "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${p0}"}]}}},
                "included": [{"type": "inAppPurchasePrices", "id": "${p0}", "attributes": {"startDate": None},
                              "relationships": {"inAppPurchasePricePoint": rel("inAppPurchasePricePoints", point["id"])}}]})
            print(" price $" + price)
        shot = call("GET", f"/v2/inAppPurchases/{iap}/appStoreReviewScreenshot", ok=(200, 404))
        if not shot.get("data"):
            png = screenshot(coins, "$" + price)
            made = call("POST", "/v1/inAppPurchaseAppStoreReviewScreenshots", {"data": {
                "type": "inAppPurchaseAppStoreReviewScreenshots", "attributes": {"fileName": f"{ref}.png", "fileSize": len(png)},
                "relationships": {"inAppPurchaseV2": rel("inAppPurchases", iap)}}})["data"]
            for op in made["attributes"]["uploadOperations"]:
                r = requests.request(op["method"], op["url"], data=png[op["offset"]:op["offset"] + op["length"]],
                                     headers={h["name"]: h["value"] for h in op.get("requestHeaders", [])}, timeout=60)
                if r.status_code >= 300:
                    raise SystemExit(f"screenshot upload -> {r.status_code}")
            call("PATCH", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{made['id']}", {"data": {
                "type": "inAppPurchaseAppStoreReviewScreenshots", "id": made["id"],
                "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(png).hexdigest()}}})
            print(" review screenshot")
        state = call("GET", f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state")
        print(pid, "is", state)


if __name__ == "__main__":
    for v in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_PRIVATE_KEY"):
        if not os.environ.get(v):
            sys.exit(f"{v} is missing")
    main()
