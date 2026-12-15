/**
 * Apex controller for the chargingStationFinder LWC.
 * Runs queries and DML in user mode, so object and field permissions are enforced.
 */
public with sharing class ChargingStationController {

    @AuraEnabled(cacheable=true)
    public static List<Charging_Station__c> getAvailableStations(String city) {
        if (String.isBlank(city)) {
            return [
                SELECT Id, Name, City__c, Connector_Type__c, Price_per_kWh__c, Status__c
                FROM Charging_Station__c
                WHERE Status__c = 'Available'
                WITH USER_MODE
                ORDER BY Name
                LIMIT 50
            ];
        }
        String cityPattern = '%' + city.trim() + '%';
        return [
            SELECT Id, Name, City__c, Connector_Type__c, Price_per_kWh__c, Status__c
            FROM Charging_Station__c
            WHERE Status__c = 'Available' AND City__c LIKE :cityPattern
            WITH USER_MODE
            ORDER BY Name
            LIMIT 50
        ];
    }

    @AuraEnabled
    public static Id bookSession(Id stationId, Datetime startTime, Datetime endTime) {
        Charging_Session__c session = new Charging_Session__c(
            Charging_Station__c = stationId,
            Start_Time__c = startTime,
            End_Time__c = endTime,
            Status__c = 'Booked'
        );
        try {
            insert as user session;
        } catch (DmlException e) {
            // Show the trigger's message (e.g. double booking) in the LWC.
            AuraHandledException ex = new AuraHandledException(e.getDmlMessage(0));
            ex.setMessage(e.getDmlMessage(0));
            throw ex;
        }
        return session.Id;
    }
}
