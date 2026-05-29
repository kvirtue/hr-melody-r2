String cartUrl = 'https://trailsignup-c5eb70e400b1f2.my.site.com/rooms';
List<HR_Property__c> props = [
    SELECT Id, HR_IBE_Base_URL__c
    FROM HR_Property__c
    WHERE HR_In_Scope_R2__c = true
];
for (HR_Property__c p : props) {
    p.HR_IBE_Base_URL__c = cartUrl;
}
update props;
System.debug('Updated ' + props.size() + ' properties with IBE URL: ' + cartUrl);