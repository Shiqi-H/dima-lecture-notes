"""Integration check. Only loopback addresses on the local demo project."""
import json
import uuid
from urllib.request import Request, urlopen
from urllib.error import HTTPError


def request(url, data=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    body = json.dumps(data).encode() if data is not None else None
    with urlopen(Request(url, body, headers), timeout=12) as response:
        return json.load(response)


def signup():
    return request("http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key",
                   {"email": f"{uuid.uuid4()}@example.test", "password": str(uuid.uuid4()),
                    "returnSecureToken": True})


owner, other = signup(), signup()
base = ("http://127.0.0.1:18080/v1/projects/demo-dima-rules/databases/"
        "(default)/documents/users/" + owner["localId"])
for collection in ("study", "terms", "transcripts"):
    doc = request(f"{base}/{collection}", {"fields": {"demo": {"booleanValue": True}}},
                  owner["idToken"])
    url = f"{base}/{collection}/" + doc["name"].split("/")[-1]
    assert request(url, token=owner["idToken"]) == doc
    for token in (other["idToken"], None):
        try:
            request(url, token=token)
        except HTTPError as exc:
            assert exc.code == 403
        else:
            raise AssertionError("Unexpected cross-account read")
    print(collection, "owner OK, other and anonymous denied")
