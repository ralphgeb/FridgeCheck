"""Lamlim's App Store listing through the App Store Connect API (the key in the repository's secrets).

  python3 asc.py show                  print what the listing holds now (changes nothing)
  python3 asc.py apply listing.json    write everything in listing.json: name, subtitle, privacy link, category,
                                       each language's texts and screenshots, copyright, review notes, the build;
                                       clear what is left from Halo (other languages, old screenshots and previews)

The record is the old Halo one (com.ralphgeb.halo). Nothing is ever submitted for review: that stays Ralph's click.
Not possible through the API (done by hand in App Store Connect): the App Privacy answers, agreements, tax and banking.
Safe to run again: texts are overwritten and screenshot sets replaced.
"""
import glob, hashlib, json, os, sys, time
import jwt, requests

API = "https://api.appstoreconnect.apple.com/v1"
BUNDLE_ID = "com.ralphgeb.halo"
HERE = os.path.dirname(os.path.abspath(__file__))
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
VERSION_FIELDS = ("description", "keywords", "promotionalText", "whatsNew", "supportUrl", "marketingUrl")
INFO_FIELDS = ("name", "subtitle", "privacyPolicyUrl")


def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"},
                      os.environ["ASC_PRIVATE_KEY"].strip(), algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"].strip(), "typ": "JWT"})


S = requests.Session()


def call(method, path, body=None, ok=(200, 201, 204), soft=False, **params):
    S.headers.update({"Authorization": f"Bearer {token()}", "Content-Type": "application/json"})
    r = S.request(method, path if path.startswith("http") else API + path, params=params or None, json=body, timeout=120)
    if r.status_code not in ok:
        detail = "; ".join(f"{e.get('title')}: {e.get('detail')}" for e in r.json().get("errors", [])) if r.text else ""
        msg = f"{method} {path} -> {r.status_code} {detail[:700]}"
        if soft:
            print("::warning::" + msg)
            return None
        raise SystemExit("::error::" + msg)
    return r.json() if r.text else {}


def get(path, **params):
    return call("GET", path, **params)


def rel(kind, ident):
    return {"data": {"type": kind, "id": ident}}


def app_id():
    return get("/apps", **{"filter[bundleId]": BUNDLE_ID})["data"][0]["id"]


def editing_info(app):
    infos = get(f"/apps/{app}/appInfos")["data"]
    return next((i for i in infos if (i["attributes"].get("appStoreState") or i["attributes"].get("state")) not in ("READY_FOR_SALE", "READY_FOR_DISTRIBUTION")), infos[0])


def show():
    app = app_id()
    a = get(f"/apps/{app}")["data"]["attributes"]
    print("App", app, {k: a.get(k) for k in ("name", "primaryLocale", "contentRightsDeclaration")})
    for info in get(f"/apps/{app}/appInfos")["data"]:
        print(f"\nApp info {info['id']} state={info['attributes'].get('appStoreState') or info['attributes'].get('state')}")
        for loc in get(f"/appInfos/{info['id']}/appInfoLocalizations")["data"]:
            l = loc["attributes"]
            print(f"  [{l['locale']}] name={l.get('name')!r} subtitle={l.get('subtitle')!r} privacy={l.get('privacyPolicyUrl')!r}")
        for c in ("primaryCategory", "primarySubcategoryOne", "primarySubcategoryTwo", "secondaryCategory"):
            d = get(f"/appInfos/{info['id']}/relationships/{c}").get("data")
            print(f"  {c}: {d and d['id']}")
    for v in get(f"/apps/{app}/appStoreVersions", **{"filter[platform]": "IOS", "limit": 5})["data"]:
        va = v["attributes"]
        b = get(f"/appStoreVersions/{v['id']}/build").get("data")
        print(f"\nVersion {va['versionString']} state={va.get('appStoreState')} build={b and b['attributes'].get('version')} copyright={va.get('copyright')!r}")
        for loc in get(f"/appStoreVersions/{v['id']}/appStoreVersionLocalizations")["data"]:
            l = loc["attributes"]
            sets = get(f"/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")["data"]
            print(f"  [{l['locale']}] desc={len(l.get('description') or '')} chars, keywords={l.get('keywords')!r}, "
                  f"shots={[s['attributes']['screenshotDisplayType'] for s in sets]}")
    builds = get("/builds", **{"filter[app]": app, "sort": "-uploadedDate", "limit": 5})["data"]
    print("\nLatest builds:", [(b["attributes"]["version"], b["attributes"].get("processingState")) for b in builds])


def the_version(app, wanted):
    """The version being prepared, renamed to `wanted` (Apple allows one at a time), or a new one."""
    for v in get(f"/apps/{app}/appStoreVersions", **{"filter[platform]": "IOS", "limit": 10})["data"]:
        a = v["attributes"]
        if a.get("appStoreState") in EDITABLE:
            if a["versionString"] != wanted:
                print(f"Version {a['versionString']} renamed {wanted}")
                call("PATCH", f"/appStoreVersions/{v['id']}", {"data": {"type": "appStoreVersions", "id": v["id"], "attributes": {"versionString": wanted}}})
            return v["id"]
    print(f"Version {wanted} created")
    return call("POST", "/appStoreVersions", {"data": {"type": "appStoreVersions", "attributes": {"platform": "IOS", "versionString": wanted},
                                                       "relationships": {"app": rel("apps", app)}}})["data"]["id"]


def upsert(kind, parent_rel, parent_id, existing, locale, attrs):
    attrs = {k: v for k, v in attrs.items() if v is not None}
    for loc in existing:
        if loc["attributes"]["locale"] == locale:
            call("PATCH", f"/{kind}/{loc['id']}", {"data": {"type": kind, "id": loc["id"], "attributes": attrs}})
            return loc["id"]
    return call("POST", f"/{kind}", {"data": {"type": kind, "attributes": {"locale": locale, **attrs},
                                              "relationships": {parent_rel: rel(parent_rel + "s", parent_id)}}})["data"]["id"]


def clear_media(loc_id, keep):
    """Removes Halo's screenshot sets (other than `keep`) and app previews from one language."""
    for s in get(f"/appStoreVersionLocalizations/{loc_id}/appScreenshotSets")["data"]:
        if s["attributes"]["screenshotDisplayType"] not in keep:
            call("DELETE", f"/appScreenshotSets/{s['id']}", soft=True)
            print(f"  removed old screenshots {s['attributes']['screenshotDisplayType']}")
    for s in get(f"/appStoreVersionLocalizations/{loc_id}/appPreviewSets")["data"]:
        call("DELETE", f"/appPreviewSets/{s['id']}", soft=True)
        print(f"  removed old preview set {s['attributes'].get('previewType')}")


def upload_set(loc_id, display, folder):
    files = sorted(glob.glob(os.path.join(HERE, folder, "*.png")))
    if not files:
        print(f"::warning::no pictures in {folder}, screenshots left as they are")
        return
    sets = get(f"/appStoreVersionLocalizations/{loc_id}/appScreenshotSets")["data"]
    sid = next((s["id"] for s in sets if s["attributes"]["screenshotDisplayType"] == display), None)
    if sid:
        for old in get(f"/appScreenshotSets/{sid}/appScreenshots")["data"]:
            call("DELETE", f"/appScreenshots/{old['id']}")
    else:
        sid = call("POST", "/appScreenshotSets", {"data": {"type": "appScreenshotSets", "attributes": {"screenshotDisplayType": display},
                   "relationships": {"appStoreVersionLocalization": rel("appStoreVersionLocalizations", loc_id)}}})["data"]["id"]
    ids = []
    for f in files:
        data = open(f, "rb").read()
        shot = call("POST", "/appScreenshots", {"data": {"type": "appScreenshots", "attributes": {"fileName": os.path.basename(f), "fileSize": len(data)},
                    "relationships": {"appScreenshotSet": rel("appScreenshotSets", sid)}}})["data"]
        for op in shot["attributes"]["uploadOperations"]:
            r = requests.request(op["method"], op["url"], data=data[op["offset"]: op["offset"] + op["length"]],
                                 headers={h["name"]: h["value"] for h in op.get("requestHeaders", [])}, timeout=120)
            if r.status_code >= 300:
                raise SystemExit(f"::error::upload of {f} answered {r.status_code}")
        call("PATCH", f"/appScreenshots/{shot['id']}", {"data": {"type": "appScreenshots", "id": shot["id"],
             "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
        ids.append(shot["id"])
    states = []
    for _ in range(60):
        states = [get(f"/appScreenshots/{i}")["data"]["attributes"].get("assetDeliveryState", {}).get("state") for i in ids]
        if all(s == "COMPLETE" for s in states) or any(s == "FAILED" for s in states):
            break
        time.sleep(5)
    print(f"  {display}: {len(ids)} pictures from {folder} {states}")


def age_rating(info):
    """The age rating answers: a cartoon tidy-up game with no violence, no web, no chat, optional ads.
    Ralph wants the game for 12 and up (not made for young children), so the 13+ override is asked for
    where the API offers it; each newer answer is tried on its own, as Apple adds and renames them."""
    d = get(f"/appInfos/{info['id']}/ageRatingDeclaration").get("data")
    if not d:
        print("::warning::no age rating declaration to fill"); return
    def put(attrs):
        return call("PATCH", f"/ageRatingDeclarations/{d['id']}", {"data": {"type": "ageRatingDeclarations", "id": d["id"], "attributes": attrs}}, soft=True)
    none = {k: "NONE" for k in ("alcoholTobaccoOrDrugUseOrReferences", "contests", "gamblingSimulated", "horrorOrFearThemes",
            "matureOrSuggestiveThemes", "medicalOrTreatmentInformation", "profanityOrCrudeHumor", "sexualContentGraphicAndNudity",
            "sexualContentOrNudity", "violenceCartoonOrFantasy", "violenceRealistic", "violenceRealisticProlongedGraphicOrSadistic")}
    answers = {**none, "unrestrictedWebAccess": False, "gambling": False, "lootBox": False, "gunsOrOtherWeapons": "NONE",
               "advertising": True, "messagingAndChat": False, "socialMedia": False, "userGeneratedContent": False,
               "parentalControls": False, "ageAssurance": False, "healthOrWellnessTopics": False}
    # Apple takes every answer in one request (and can't be read back); try with the 13+ override, then without
    for extra in ({"ageRatingOverrideV2": "THIRTEEN_PLUS"}, {}):
        if put({**answers, **extra}) is not None:
            print("Age rating written", extra or "(no override: Apple works the rating out from the answers)")
            return
    print("::warning::age rating not written; answer the questions in App Store Connect")


def apply(listing):
    app = app_id()
    # the app as a whole: no third-party content
    call("PATCH", f"/apps/{app}", {"data": {"type": "apps", "id": app, "attributes": {"contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}}, soft=True)
    info = editing_info(app)
    # category: Games › Puzzle, Family
    c = listing["category"]
    call("PATCH", f"/appInfos/{info['id']}", {"data": {"type": "appInfos", "id": info["id"], "relationships": {
        k: rel("appCategories", v) for k, v in c.items()}}}, soft=True)
    print("Category:", c)
    age_rating(info)
    vid = the_version(app, listing["version"])
    call("PATCH", f"/appStoreVersions/{vid}", {"data": {"type": "appStoreVersions", "id": vid, "attributes": {"copyright": listing["copyright"]}}}, soft=True)
    wanted = listing["languages"]
    # Halo's other languages go (a listing in a language Lamlim isn't written in would show Halo's texts)
    primary = get(f"/apps/{app}")["data"]["attributes"].get("primaryLocale")
    for loc in get(f"/appStoreVersions/{vid}/appStoreVersionLocalizations")["data"]:
        l = loc["attributes"]["locale"]
        if l not in wanted and l != primary and not l.startswith("en"):
            call("DELETE", f"/appStoreVersionLocalizations/{loc['id']}", soft=True); print(f"removed version language {l}")
    for loc in get(f"/appInfos/{info['id']}/appInfoLocalizations")["data"]:
        l = loc["attributes"]["locale"]
        if l not in wanted and l != primary and not l.startswith("en"):
            call("DELETE", f"/appInfoLocalizations/{loc['id']}", soft=True); print(f"removed app info language {l}")
    # other English listings (en-GB, en-AU...) and the primary language get the English texts
    langs = dict(wanted)
    for loc in get(f"/appStoreVersions/{vid}/appStoreVersionLocalizations")["data"]:
        l = loc["attributes"]["locale"]
        if l not in langs and (l.startswith("en") or l == primary):
            langs[l] = wanted["en-US"]
    if primary and primary not in langs:
        langs[primary] = wanted["en-US"]
    for locale, t in langs.items():
        info_locs = get(f"/appInfos/{info['id']}/appInfoLocalizations")["data"]
        upsert("appInfoLocalizations", "appInfo", info["id"], info_locs, locale, {k: t.get(k) for k in INFO_FIELDS})
        ver_locs = get(f"/appStoreVersions/{vid}/appStoreVersionLocalizations")["data"]
        fields = {k: t.get(k) for k in VERSION_FIELDS if k != "whatsNew"}
        loc_id = upsert("appStoreVersionLocalizations", "appStoreVersion", vid, ver_locs, locale, fields)
        # "What's new" is refused on an app's first version; fine either way
        call("PATCH", f"/appStoreVersionLocalizations/{loc_id}", {"data": {"type": "appStoreVersionLocalizations", "id": loc_id,
             "attributes": {"whatsNew": t.get("whatsNew")}}}, soft=True)
        print(f"{locale}: texts written")
        shots = t.get("screenshots") or {}
        clear_media(loc_id, keep=set(shots))
        for display, folder in shots.items():
            upload_set(loc_id, display, folder)
    if listing.get("reviewNotes"):
        r = get(f"/appStoreVersions/{vid}/appStoreReviewDetail").get("data")
        if r:
            call("PATCH", f"/appStoreReviewDetails/{r['id']}", {"data": {"type": "appStoreReviewDetails", "id": r["id"],
                 "attributes": {"notes": listing["reviewNotes"], "demoAccountRequired": False}}}, soft=True)
        else:
            call("POST", "/appStoreReviewDetails", {"data": {"type": "appStoreReviewDetails", "attributes": {"notes": listing["reviewNotes"], "demoAccountRequired": False},
                 "relationships": {"appStoreVersion": rel("appStoreVersions", vid)}}}, soft=True)
        print("Review notes written")
    builds = get("/builds", **{"filter[app]": app, "filter[version]": listing["build"]})["data"]
    if builds:
        call("PATCH", f"/appStoreVersions/{vid}/relationships/build", {"data": {"type": "builds", "id": builds[0]["id"]}}, soft=True)
        print(f"Build {listing['build']} attached to version {listing['version']}")
    else:
        print(f"::warning::build {listing['build']} isn't in App Store Connect yet; attach it later")
    print("Done. Nothing was submitted for review.")


if __name__ == "__main__":
    if sys.argv[1:2] == ["show"]:
        show()
    elif sys.argv[1:2] == ["apply"]:
        apply(json.load(open(sys.argv[2])))
    else:
        raise SystemExit(__doc__)
