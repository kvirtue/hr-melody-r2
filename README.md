# Harmony — Hard Rock Agentforce Demo

A deterministic, FSM-driven Agentforce booking concierge that walks a guest through property selection, room browsing, Unity loyalty authentication, and handoff to the Hard Rock Internet Booking Engine (IBE) via a deep-link URL.

**Agent API name:** `Harmony` | **Display name:** Melody  
**Architecture:** Agent Script `.agent` DSL + Autolaunched Flows + `@InvocableMethod` Apex  
**Data:** All integrations are mocked — no live SHR Windsurfer or Unity Loyalty callouts required

---

## Prerequisites

- [Salesforce CLI (`sf`) v2+](https://developer.salesforce.com/docs/atlas.en-us.sfdx_setup.meta/sfdx_setup/sfdx_setup_install_cli.htm)
- VS Code with the [Salesforce Extensions](https://marketplace.visualstudio.com/items?itemName=salesforce.salesforcedx-vscode) pack and the [Agentforce DX](https://developer.salesforce.com/docs/ai/agentforce/guide/agent-dx-set-up-env.html) extension
- An Agentforce-enabled Salesforce org (Service Cloud + Agentforce licences, Enhanced Messaging / Embedded Service Chat 2.0)

---

## Quick Start

### 1. Authorize your org

```bash
sf org login web --alias <YOUR_ORG>
```

### 2. Set the agent runtime user

Open `force-app/main/default/aiAuthoringBundles/Harmony/Harmony.agent` and replace the placeholder on line 7:

```yaml
default_agent_user: "REPLACE_WITH_AGENT_USER@your-org.com"
```

The runtime user must exist in the org and have the `HR_Melody_Agent` permission set assigned.

### 3. Deploy metadata

```bash
sf project deploy start --source-dir force-app --target-org <YOUR_ORG>
```

> **Note:** If the deploy fails on `HR_Total_Events__c` (roll-up summary on `HR_Booking_Session__c`), deploy the child object first, then re-deploy:
> ```bash
> sf project deploy start --source-dir force-app/main/default/objects/HR_Booking_Event__c \
>   --target-org <YOUR_ORG>
> sf project deploy start --source-dir force-app --target-org <YOUR_ORG>
> ```

### 4. Deploy Lightning Type bundles separately (required for carousel rendering)

```bash
sf project deploy start \
  --source-dir force-app/main/default/lightningTypes/hotelCarousel \
  --source-dir force-app/main/default/lightningTypes/roomCarousel \
  --target-org <YOUR_ORG>
```

### 5. Assign permission sets

```bash
sf org assign permset --name HR_Melody_Agent --target-org <YOUR_ORG>
```

### 6. Seed properties and rooms

```bash
sf apex run --file scripts/apex/seed_properties_rooms.apex --target-org <YOUR_ORG>
```

This seeds 7 `HR_Property__c` records and 3 `HR_Room__c` records per property (21 total).

### 7. Set the IBE base URL on properties

Edit `scripts/apex/cartURL.apex` — replace the placeholder URL with your org's Experience Cloud rooms page — then run:

```bash
sf apex run --file scripts/apex/cartURL.apex --target-org <YOUR_ORG>
```

### 8. Activate and publish the agent

1. In Setup → Agent Builder, open **Harmony** and click **Activate**
2. Assign the agent to your Embedded Messaging deployment

### 9. Create and publish an Embedded Messaging deployment (Enhanced Chat 2.0)

In Setup → Embedded Service Deployments:
1. Create a new **Messaging for Web** deployment
2. Select the Harmony agent
3. Configure your Experience Cloud site domain as the allowed origin
4. Click **Save** then **Publish**

### 10. Run the smoke test

```bash
./scripts/smoke-test-june2.sh <YOUR_ORG>
```

---

## Demo Walkthrough

See [`docs/demo/demo-scenario-map.md`](docs/demo/demo-scenario-map.md) for the full scenario map covering:

- **HP1** — Standard room booking (primary)
- **HP2** — Unity member booking with loyalty rates and comp eligibility
- **HP3** — Reservation management (self-service lookup)
- **HP4** — Escalation to live agent
- Edge cases: Ottawa children block, Bristol age warning, 5+ guest cap

**Demo test emails for Unity lookup:**
| Email | Tier | Points | Comp eligible |
|---|---|---|---|
| `diamond@example.com` | Diamond | 120,000 | Yes |
| `platinum@example.com` | Platinum | 55,000 | No |
| `gold@example.com` | Gold | 10,000 | No |

---

## Project Layout

```
force-app/main/default/
├── aiAuthoringBundles/Harmony/    # Agent Script (.agent file)
├── classes/                        # Apex — BuildIBEUrl, LogBookingEvent, LookupPropertyId,
│                                   #        MockUnityLookup, FindRoomsDirect, DTOs + tests
├── flows/                          # 4 flows: Find_Hotels_Flow, Find_Rooms_Direct_Flow,
│                                   #          GetProperties, GetRooms
├── lightningTypes/                 # hotelReservation, roomReservation CLT bundles
├── lwc/                            # 8 components: hotel + room carousel chain
├── objects/                        # HR_Property__c, HR_Room__c, HR_Booking_Session__c,
│                                   # HR_Booking_Event__c, AF_Property_Code_Mapping__c,
│                                   # MessagingSession extensions
├── permissionsets/                 # HR_Admin, HR_Melody_Agent
├── permissionsetgroups/            # AFDX_Agent_Perms, AFDX_User_Perms
├── staticresources/                # hr_properties (images), hr_rooms (images)
└── tabs/
scripts/
├── apex/
│   ├── seed_properties_rooms.apex  # Idempotent seed for 7 properties + 21 rooms
│   ├── smoke_melody_r2.apex        # Post-deploy FSM walk verification
│   └── cartURL.apex                # Update IBE base URL on all in-scope properties
└── smoke-test-june2.sh             # 15-check pre-demo smoke test
docs/demo/
└── demo-scenario-map.md            # Scenario map, edge cases, pre-demo checklist
```

---

## Known Deploy Gotchas

| Issue | Fix |
|---|---|
| `fieldPermissions` on required fields rejected | Remove `<fieldPermissions>` entries for required fields from `HR_Melody_Agent.permissionset-meta.xml` |
| Master-Detail field with `<required>true</required>` fails | Remove the `<required>` tag — MD fields are inherently required |
| `HR_IBE_Base_URL__c` over 255 characters | The Url field type caps at 255 chars; keep IBE base URLs short |
| `HR_Rate_Code__c` invalid picklist value | Valid values only: `STANDARD`, `MEMBER_UNITY`, `COMP` |
| Carousels render blank in Embedded Messaging | Re-deploy `lightningTypes/hotelCarousel` + `lightningTypes/roomCarousel` separately (Step 4 above), then re-publish the Embedded Service deployment |
| Roll-up summary field deploy error | Deploy `HR_Booking_Event__c` object first, then full deploy (Step 3 note above) |
