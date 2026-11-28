# App Store Connect: KROV derlemelerinin işlenme ve TestFlight durumunu yazdırır (salt okunur)
import os, time, json, urllib.request
import jwt
kid, iss = os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"]
key = open(os.path.expanduser(f"~/private_keys/AuthKey_{kid}.p8")).read()
tok = jwt.encode({"iss": iss, "iat": int(time.time()), "exp": int(time.time()) + 1200, "aud": "appstoreconnect-v1"}, key, algorithm="ES256", headers={"kid": kid})
def call(path):
    req = urllib.request.Request("https://api.appstoreconnect.apple.com" + path, headers={"Authorization": "Bearer " + tok})
    with urllib.request.urlopen(req) as r: return json.loads(r.read())
apps = call("/v1/apps?filter[bundleId]=tr.rahimov.app")["data"]
app = apps[0]["id"]
b = call(f"/v1/builds?filter[app]={app}&sort=-uploadedDate&limit=6&include=preReleaseVersion,buildBetaDetail")
inc = {(i["type"], i["id"]): i["attributes"] for i in b.get("included", [])}
for x in b["data"]:
    a = x["attributes"]; r = x["relationships"]
    pv = inc.get(("preReleaseVersions", (r["preReleaseVersion"]["data"] or {}).get("id")), {})
    bd = inc.get(("buildBetaDetails", (r["buildBetaDetail"]["data"] or {}).get("id")), {})
    print(f"surum {pv.get('version')} derleme {a.get('version')} | isleme: {a.get('processingState')} | yuklenme: {a.get('uploadedDate')} | sifreleme: {a.get('usesNonExemptEncryption')} | ic test: {bd.get('internalBuildState')} | dis test: {bd.get('externalBuildState')} | suresi doldu: {a.get('expired')}")
v = call(f"/v1/apps/{app}/appStoreVersions?limit=3")["data"]
for x in v: print("magaza surumu", x["attributes"].get("versionString"), "|", x["attributes"].get("appStoreState"))
