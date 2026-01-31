trigger BookingTrigger on Booking__c (after update) {
    if (Trigger.isAfter && Trigger.isUpdate) {
        BookingTriggerHelper.logHistory(Trigger.new, Trigger.oldMap);
    }
}