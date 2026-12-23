import re, os

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

for term in ["/auth/", "gateway.enqueue(", "gateway.poll(", "gateway.report(", "gateway.resourceEvent(", "gateway.bootStage(", "gateway.getDataRoot("]:
    idxs = [m.start() for m in re.finditer(re.escape(term), text)]
    print(f"\n######## {term} ({len(idxs)}) ########")
    for pos in idxs[:5]:
        print(text[max(0, pos - 500): pos + 800].replace("\r", ""))
        print("-----")

# Print the agent integration tail (last 30k chars)
print("\n\n######## TAIL 28000 chars ########")
print(text[-28000:])
