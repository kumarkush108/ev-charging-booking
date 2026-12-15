// Sample stations for trying the app: sf apex run --file scripts/sample-data.apex
insert new List<Charging_Station__c>{
    new Charging_Station__c(Name = 'Sector 62 Hub', City__c = 'Noida', Connector_Type__c = 'CCS2', Price_per_kWh__c = 18, Status__c = 'Available'),
    new Charging_Station__c(Name = 'Indirapuram Fast Charge', City__c = 'Ghaziabad', Connector_Type__c = 'CCS2', Price_per_kWh__c = 17, Status__c = 'Available'),
    new Charging_Station__c(Name = 'Connaught Place EV Point', City__c = 'Delhi', Connector_Type__c = 'Type 2', Price_per_kWh__c = 21, Status__c = 'Available'),
    new Charging_Station__c(Name = 'Cyber City Point', City__c = 'Gurugram', Connector_Type__c = 'Type 2', Price_per_kWh__c = 20, Status__c = 'Offline')
};
