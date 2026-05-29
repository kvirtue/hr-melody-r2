// ============================================================
// Melody R2 — Seed Data: HR_Property__c + HR_Room__c
// Idempotent: deletes existing seed records before inserting.
// Run as Anonymous Apex after Section 1 deploy.
// Source: docs/staging/build.md §1.7
// ============================================================

// -- Idempotent teardown (rooms first, then properties — Lookup relationship) --
List<String> propertyCodes = new List<String>{'HWD','TPA','IMM','BRT','BST','OTT','ACY'};
List<HR_Property__c> existingProps = [
    SELECT Id FROM HR_Property__c WHERE HR_Property_Code__c IN :propertyCodes
];
if (!existingProps.isEmpty()) {
    List<Id> propIds = new List<Id>();
    for (HR_Property__c p : existingProps) propIds.add(p.Id);
    delete [SELECT Id FROM HR_Room__c WHERE HR_Property__c IN :propIds];
    delete existingProps;
    System.debug('Teardown: deleted existing seed properties and rooms.');
}

// -- Properties --
List<HR_Property__c> props = new List<HR_Property__c>{
    new HR_Property__c(
        Name = 'Hard Rock Hotel & Casino Hollywood',
        HR_Canonical_Tag__c = 'hard-rock-hollywood',
        HR_Property_Code__c = 'HWD',
        HR_City__c = 'Hollywood',
        HR_State_Province__c = 'FL',
        HR_Country__c = 'US',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.seminolehardrockhollywood.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 1,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10001',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Hollywood.jpg'
    ),
    new HR_Property__c(
        Name = 'Hard Rock Hotel & Casino Tampa',
        HR_Canonical_Tag__c = 'hard-rock-tampa',
        HR_Property_Code__c = 'TPA',
        HR_City__c = 'Tampa',
        HR_State_Province__c = 'FL',
        HR_Country__c = 'US',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.seminolehardrocktampa.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 2,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10002',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Tampa.jpg'
    ),
    new HR_Property__c(
        Name = 'Seminole Casino Coconut Creek',
        HR_Canonical_Tag__c = 'hard-rock-immokalee',
        HR_Property_Code__c = 'IMM',
        HR_City__c = 'Immokalee',
        HR_State_Province__c = 'FL',
        HR_Country__c = 'US',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.seminoleimmokaleecasino.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 3,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10003',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Immokalee.jpg'
    ),
    new HR_Property__c(
        Name = 'Seminole Brighton Bay Casino & Hotel',
        HR_Canonical_Tag__c = 'hard-rock-brighton-bay',
        HR_Property_Code__c = 'BRT',
        HR_City__c = 'Brighton Bay',
        HR_State_Province__c = 'FL',
        HR_Country__c = 'US',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.seminolebrightoncasino.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 4,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10004',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Brighton.jpg'
    ),
    new HR_Property__c(
        Name = 'Hard Rock Hotel & Casino Bristol',
        HR_Canonical_Tag__c = 'hard-rock-bristol',
        HR_Property_Code__c = 'BST',
        HR_City__c = 'Bristol',
        HR_State_Province__c = 'England',
        HR_Country__c = 'UK',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_Children_Warning_Text__c = 'At Hard Rock Bristol, guests under 21 cannot access the casino floor, Hard Rock Live, Hard Rock Café, YOUYU, or Council Oak. Children are welcome in hotel areas only.',
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.hardrock.com/hotels/bristol',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 5,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10005',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Bristol.jpg'
    ),
    new HR_Property__c(
        Name = 'Hard Rock Hotel & Casino Ottawa',
        HR_Canonical_Tag__c = 'hard-rock-ottawa',
        HR_Property_Code__c = 'OTT',
        HR_City__c = 'Ottawa',
        HR_State_Province__c = 'Ontario',
        HR_Country__c = 'CA',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = false,
        HR_Children_Warning_Text__c = 'Hard Rock Ottawa does not permit guests under 19 on the property due to Ontario gaming regulations. We are unable to accommodate reservations for parties including minors.',
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.hardrockcasinoottawa.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 6,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10006',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Ottawa.jpg'
    ),
    new HR_Property__c(
        Name = 'Hard Rock Hotel & Casino Atlantic City',
        HR_Canonical_Tag__c = 'hard-rock-atlantic-city',
        HR_Property_Code__c = 'ACY',
        HR_City__c = 'Atlantic City',
        HR_State_Province__c = 'NJ',
        HR_Country__c = 'US',
        HR_In_Scope_R2__c = true,
        HR_Unity_Participating__c = true,
        HR_Allows_Children__c = true,
        HR_IBE_Base_URL__c = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms',
        HR_Website_Rooms_URL__c = 'https://www.hardrockatlanticcity.com/hotel/rooms',
        HR_Max_Occupants_Per_Room__c = 4,
        HR_Sort_Rank__c = 7,
        HR_Active__c = true,
        HR_SHR_Hotel_ID__c = 'SHR-10007',
        HR_Image_URL__c = '/sfsites/c/resource/hr_properties/Properties/Atlantic%20City.jpg'
    )
};

insert props;

// -- Build property code map for room seed --
Map<String, Id> propMap = new Map<String, Id>();
for (HR_Property__c p : props) {
    propMap.put(p.HR_Property_Code__c, p.Id);
}

// -- Rooms (3 per property = 21 total) --
List<HR_Room__c> rooms = new List<HR_Room__c>();

// Hollywood
rooms.add(new HR_Room__c(Name='Deluxe King', HR_Property__c=propMap.get('HWD'), HR_Room_Type_Code__c='DELUXE_KING', HR_Bed_Type__c='King', HR_View__c='Pool View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 415 sq ft\n• 1 king bed\n• Soaking tub\n• Strip view balcony\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Deluxe Double Queen', HR_Property__c=propMap.get('HWD'), HR_Room_Type_Code__c='DELUXE_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Garden View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 415 sq ft\n• 2 queen beds\n• Walk-in shower\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Rock Star Suite', HR_Property__c=propMap.get('HWD'), HR_Room_Type_Code__c='ROCKSTAR_SUITE', HR_Bed_Type__c='King', HR_View__c='Ocean View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 1000 sq ft\n• 1 king bed\n• Full bar\n• Private terrace ocean view\n• Butler service', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Tampa
rooms.add(new HR_Room__c(Name='Classic King', HR_Property__c=propMap.get('TPA'), HR_Room_Type_Code__c='CLASSIC_KING', HR_Bed_Type__c='King', HR_View__c='City View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 380 sq ft\n• 1 king bed\n• Rain shower\n• Smart TV\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Classic Double Queen', HR_Property__c=propMap.get('TPA'), HR_Room_Type_Code__c='CLASSIC_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Pool View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 380 sq ft\n• 2 queen beds\n• Pool view\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Guitar Suite', HR_Property__c=propMap.get('TPA'), HR_Room_Type_Code__c='GUITAR_SUITE', HR_Bed_Type__c='King', HR_View__c='Bay View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 850 sq ft\n• 1 king bed\n• Bay view\n• Full living room\n• Soaking tub', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Immokalee
rooms.add(new HR_Room__c(Name='Standard King', HR_Property__c=propMap.get('IMM'), HR_Room_Type_Code__c='STD_KING', HR_Bed_Type__c='King', HR_View__c='Garden View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 350 sq ft\n• 1 king bed\n• Marble bath\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Standard Double Queen', HR_Property__c=propMap.get('IMM'), HR_Room_Type_Code__c='STD_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Garden View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 350 sq ft\n• 2 queen beds\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Seminole Suite', HR_Property__c=propMap.get('IMM'), HR_Room_Type_Code__c='SEMINOLE_SUITE', HR_Bed_Type__c='King', HR_View__c='Courtyard View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 700 sq ft\n• 1 king bed\n• Separate living room\n• Kitchenette\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Brighton Bay
rooms.add(new HR_Room__c(Name='Lakeside King', HR_Property__c=propMap.get('BRT'), HR_Room_Type_Code__c='LAKESIDE_KING', HR_Bed_Type__c='King', HR_View__c='Lake View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 370 sq ft\n• 1 king bed\n• Lake view balcony\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Lakeside Double Queen', HR_Property__c=propMap.get('BRT'), HR_Room_Type_Code__c='LAKESIDE_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Lake View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 370 sq ft\n• 2 queen beds\n• Lake view\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Brighton Suite', HR_Property__c=propMap.get('BRT'), HR_Room_Type_Code__c='BRIGHTON_SUITE', HR_Bed_Type__c='King', HR_View__c='Lake View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 650 sq ft\n• 1 king bed\n• Panoramic lake view\n• Full bar\n• Soaking tub', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Bristol
rooms.add(new HR_Room__c(Name='Classic King', HR_Property__c=propMap.get('BST'), HR_Room_Type_Code__c='BST_CLASSIC_KING', HR_Bed_Type__c='King', HR_View__c='City View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 350 sq ft\n• 1 king bed\n• Bristol city view\n• Free WiFi\n• Rain shower', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Classic Twin', HR_Property__c=propMap.get('BST'), HR_Room_Type_Code__c='BST_CLASSIC_TWIN', HR_Bed_Type__c='Twin', HR_View__c='City View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=2, HR_Key_Details__c='• 350 sq ft\n• 2 twin beds\n• City view\n• Free WiFi', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin.jpg'));
rooms.add(new HR_Room__c(Name='Bristol Rock Suite', HR_Property__c=propMap.get('BST'), HR_Room_Type_Code__c='BST_ROCK_SUITE', HR_Bed_Type__c='King', HR_View__c='Harbourside View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 800 sq ft\n• 1 king bed\n• Harbourside view\n• Living room\n• Complimentary minibar', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Ottawa
rooms.add(new HR_Room__c(Name='Deluxe King', HR_Property__c=propMap.get('OTT'), HR_Room_Type_Code__c='OTT_DELUXE_KING', HR_Bed_Type__c='King', HR_View__c='City View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 400 sq ft\n• 1 king bed\n• Ottawa skyline view\n• Free WiFi\n• Marble bath', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Deluxe Double Queen', HR_Property__c=propMap.get('OTT'), HR_Room_Type_Code__c='OTT_DELUXE_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Rideau Canal View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 400 sq ft\n• 2 queen beds\n• Canal view\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Ottawa Suite', HR_Property__c=propMap.get('OTT'), HR_Room_Type_Code__c='OTT_SUITE', HR_Bed_Type__c='King', HR_View__c='Parliament View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 900 sq ft\n• 1 king bed\n• Parliament Hill view\n• Full bar\n• Butler service', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

// Atlantic City
rooms.add(new HR_Room__c(Name='Boardwalk King', HR_Property__c=propMap.get('ACY'), HR_Room_Type_Code__c='ACY_BWK_KING', HR_Bed_Type__c='King', HR_View__c='Boardwalk View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=1, HR_Key_Details__c='• 420 sq ft\n• 1 king bed\n• Boardwalk and ocean view\n• Free WiFi\n• Soaking tub', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/King-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Boardwalk Double Queen', HR_Property__c=propMap.get('ACY'), HR_Room_Type_Code__c='ACY_BWK_DBL_QUEEN', HR_Bed_Type__c='Queen', HR_View__c='Ocean View', HR_Max_Occupancy__c=4, HR_Sort_Rank__c=2, HR_Key_Details__c='• 420 sq ft\n• 2 queen beds\n• Ocean view\n• Free WiFi\n• Sleeps 4', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Twin-Deluxe.jpg'));
rooms.add(new HR_Room__c(Name='Atlantic City Rock Suite', HR_Property__c=propMap.get('ACY'), HR_Room_Type_Code__c='ACY_ROCK_SUITE', HR_Bed_Type__c='King', HR_View__c='Ocean View', HR_Max_Occupancy__c=2, HR_Sort_Rank__c=3, HR_Key_Details__c='• 1100 sq ft\n• 1 king bed\n• Full ocean view penthouse\n• Private bar\n• Living and dining room', HR_Active__c=true, HR_Image_URL__c='/sfsites/c/resource/hr_rooms/Rooms/Suite.jpg'));

insert rooms;

System.debug('Inserted ' + props.size() + ' properties and ' + rooms.size() + ' rooms.');
