public with sharing class BookingTriggerHelper {

    public static void logHistory(List<Booking__c> newBookings, Map<Id, Booking__c> oldMap) {

        // Collect Booking Ids
        Set<Id> bookingIds = new Set<Id>();
        for (Booking__c b : newBookings) {
            bookingIds.add(b.Id);
        }

        // Fetch existing Booking History records
        Map<Id, Booking_History__c> historyByBookingId = new Map<Id, Booking_History__c>();
        for (Booking_History__c bh : [
            SELECT Id, Booking__c, Field_Changed__c, Old_Value__c, New_Value__c
            FROM Booking_History__c
            WHERE Booking__c IN :bookingIds
        ]) {
            historyByBookingId.put(bh.Booking__c, bh);
        }

        List<Booking_History__c> recordsToInsert = new List<Booking_History__c>();
        List<Booking_History__c> recordsToUpdate = new List<Booking_History__c>();

        for (Booking__c newRec : newBookings) {
            Booking__c oldRec = oldMap.get(newRec.Id);
            if (oldRec == null) continue;

            List<String> changedFields = new List<String>();
            String oldStatus;
            String newStatus;

            // Status change
            if (newRec.Status__c != oldRec.Status__c) {
                changedFields.add('Status');
                oldStatus = oldRec.Status__c;
                newStatus = newRec.Status__c;
            }

            // Delivery Date change (field name only)
            if (newRec.Delivery_Date__c != oldRec.Delivery_Date__c) {
                changedFields.add('Delivery Date');
            }

            if (changedFields.isEmpty()) continue;

            if (historyByBookingId.containsKey(newRec.Id)) {
                // 🔁 Update existing history record
                Booking_History__c existing = historyByBookingId.get(newRec.Id);

                // Append field names
                existing.Field_Changed__c =
                    existing.Field_Changed__c == null
                        ? String.join(changedFields, ', ')
                        : existing.Field_Changed__c + ', ' + String.join(changedFields, ', ');

                // Store ONLY latest status values (no separators)
                if (oldStatus != null) {
                    existing.Old_Value__c = oldStatus;
                }
                if (newStatus != null) {
                    existing.New_Value__c = newStatus;
                }

                existing.Change_Date__c = System.now();
                existing.Changed_By__c  = newRec.Contact__c;

                recordsToUpdate.add(existing);

            } else {
                // ➕ Insert new history record
                recordsToInsert.add(new Booking_History__c(
                    Booking__c       = newRec.Id,
                    Field_Changed__c = String.join(changedFields, ', '),
                    Old_Value__c     = oldStatus,
                    New_Value__c     = newStatus,
                    Change_Date__c   = System.now(),
                    Changed_By__c    = newRec.Contact__c
                ));
            }
        }

        if (!recordsToInsert.isEmpty()) insert recordsToInsert;
        if (!recordsToUpdate.isEmpty()) update recordsToUpdate;
    }
}