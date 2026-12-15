@IsTest
private class ChargingSessionTest {

    @TestSetup
    static void setup() {
        insert new List<Charging_Station__c>{
            new Charging_Station__c(Name = 'Sector 62 Hub', City__c = 'Noida', Connector_Type__c = 'CCS2', Price_per_kWh__c = 18, Status__c = 'Available'),
            new Charging_Station__c(Name = 'Cyber City Point', City__c = 'Gurugram', Connector_Type__c = 'Type 2', Price_per_kWh__c = 20, Status__c = 'Offline')
        };
    }

    static Id noidaStation() {
        return [SELECT Id FROM Charging_Station__c WHERE City__c = 'Noida' LIMIT 1].Id;
    }

    static Datetime at(Integer hour, Integer minute) {
        return Datetime.newInstance(2030, 1, 1, hour, minute, 0);
    }

    static Charging_Session__c session(Id stationId, Datetime startTime, Datetime endTime, String status) {
        return new Charging_Session__c(Charging_Station__c = stationId, Start_Time__c = startTime, End_Time__c = endTime, Status__c = status);
    }

    @IsTest
    static void overlappingBookingIsBlocked() {
        Id st = noidaStation();
        insert session(st, at(10, 0), at(11, 0), 'Booked');
        Database.SaveResult r = Database.insert(session(st, at(10, 30), at(11, 30), 'Booked'), false);
        System.assert(!r.isSuccess(), 'Overlapping booking should fail');
        System.assertEquals('This station is already booked for that time.', r.getErrors()[0].getMessage());
    }

    @IsTest
    static void backToBackBookingIsAllowed() {
        Id st = noidaStation();
        insert session(st, at(10, 0), at(11, 0), 'Booked');
        insert session(st, at(11, 0), at(12, 0), 'Booked');
        System.assertEquals(2, [SELECT COUNT() FROM Charging_Session__c]);
    }

    @IsTest
    static void overlapInsideSameBatchIsBlocked() {
        Id st = noidaStation();
        List<Database.SaveResult> rs = Database.insert(new List<Charging_Session__c>{
            session(st, at(9, 0), at(10, 0), 'Booked'),
            session(st, at(9, 30), at(10, 30), 'Booked')
        }, false);
        System.assert(rs[0].isSuccess());
        System.assert(!rs[1].isSuccess());
    }

    @IsTest
    static void cancelledSessionDoesNotBlock() {
        Id st = noidaStation();
        insert session(st, at(10, 0), at(11, 0), 'Cancelled');
        insert session(st, at(10, 0), at(11, 0), 'Booked');
        System.assertEquals(2, [SELECT COUNT() FROM Charging_Session__c]);
    }

    @IsTest
    static void endBeforeStartIsBlocked() {
        Database.SaveResult r = Database.insert(session(noidaStation(), at(11, 0), at(10, 0), 'Booked'), false);
        System.assertEquals('End Time must be after Start Time.', r.getErrors()[0].getMessage());
    }

    @IsTest
    static void updatingOwnTimesIsAllowed() {
        Charging_Session__c s = session(noidaStation(), at(10, 0), at(11, 0), 'Booked');
        insert s;
        // Update only the changed field: the master-detail field can't be edited after insert.
        update new Charging_Session__c(Id = s.Id, End_Time__c = at(11, 30));
        System.assertEquals(at(11, 30), [SELECT End_Time__c FROM Charging_Session__c WHERE Id = :s.Id].End_Time__c);
    }

    @IsTest
    static void controllerReturnsOnlyAvailableStations() {
        System.assertEquals(1, ChargingStationController.getAvailableStations(null).size());
        System.assertEquals(1, ChargingStationController.getAvailableStations('noi').size());
        System.assertEquals(0, ChargingStationController.getAvailableStations('Gurugram').size());
    }

    @IsTest
    static void controllerBooksAndReportsClash() {
        Id st = noidaStation();
        System.assertNotEquals(null, ChargingStationController.bookSession(st, at(14, 0), at(15, 0)));
        try {
            ChargingStationController.bookSession(st, at(14, 30), at(15, 30));
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assertEquals('This station is already booked for that time.', e.getMessage());
        }
    }
}
