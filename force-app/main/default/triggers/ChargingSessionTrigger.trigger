/**
 * One trigger per object; all logic lives in ChargingSessionTriggerHandler.
 */
trigger ChargingSessionTrigger on Charging_Session__c (before insert, before update) {
    ChargingSessionTriggerHandler.preventOverlaps(Trigger.new);
}
