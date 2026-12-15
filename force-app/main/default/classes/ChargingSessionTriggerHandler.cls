/**
 * Business rules for Charging_Session__c.
 * Stops double bookings: a station can't have two Booked sessions whose times overlap.
 * Bulk-safe: one SOQL query for the whole batch, results grouped in a Map.
 */
public with sharing class ChargingSessionTriggerHandler {

    public static void preventOverlaps(List<Charging_Session__c> sessions) {
        Set<Id> stationIds = new Set<Id>();
        for (Charging_Session__c s : sessions) {
            if (s.End_Time__c <= s.Start_Time__c) {
                s.addError('End Time must be after Start Time.');
            } else if (s.Status__c == 'Booked') {
                stationIds.add(s.Charging_Station__c);
            }
        }
        if (stationIds.isEmpty()) {
            return;
        }

        Map<Id, List<Charging_Session__c>> bookedByStation = new Map<Id, List<Charging_Session__c>>();
        for (Charging_Session__c b : [
            SELECT Id, Charging_Station__c, Start_Time__c, End_Time__c
            FROM Charging_Session__c
            WHERE Charging_Station__c IN :stationIds AND Status__c = 'Booked'
        ]) {
            addToMap(bookedByStation, b);
        }

        for (Charging_Session__c s : sessions) {
            if (s.Status__c != 'Booked' || s.End_Time__c <= s.Start_Time__c) {
                continue;
            }
            List<Charging_Session__c> existing = bookedByStation.get(s.Charging_Station__c);
            Boolean clash = false;
            if (existing != null) {
                for (Charging_Session__c b : existing) {
                    // On update, a record must not clash with its own saved version.
                    Boolean sameRecord = s.Id != null && b.Id == s.Id;
                    if (!sameRecord && s.Start_Time__c < b.End_Time__c && s.End_Time__c > b.Start_Time__c) {
                        clash = true;
                        break;
                    }
                }
            }
            if (clash) {
                s.addError('This station is already booked for that time.');
            } else {
                // Also catches two overlapping sessions inside the same batch.
                addToMap(bookedByStation, s);
            }
        }
    }

    private static void addToMap(Map<Id, List<Charging_Session__c>> m, Charging_Session__c s) {
        if (!m.containsKey(s.Charging_Station__c)) {
            m.put(s.Charging_Station__c, new List<Charging_Session__c>());
        }
        m.get(s.Charging_Station__c).add(s);
    }
}
