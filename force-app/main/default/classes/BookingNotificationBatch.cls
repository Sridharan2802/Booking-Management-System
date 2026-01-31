public class BookingNotificationBatch implements Database.Batchable<SObject>, Database.Stateful {
    
    private String query;
    public Integer totalNotificationsSent = 0;

    public BookingNotificationBatch() {
        // Updated query to include the Primary Contact lookup
        this.query = 'SELECT Id, Status__c, Delivery_Address__c, Logistic_Company__c, Account__c, Contact__r.Email ' +
                     'FROM Booking__c ' +
                     'WHERE Delivery_Date__c = TODAY';
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Booking__c> scope) {
        Set<Id> accountIds = new Set<Id>();
        for (Booking__c b : scope) {
            if (b.Account__c != null) accountIds.add(b.Account__c);
        }

        // Map Accounts to all related Contacts via AccountContactRelation
        Map<Id, Set<String>> accountToEmailsMap = new Map<Id, Set<String>>();
        for (AccountContactRelation acr : [
            SELECT AccountId, Contact.Email 
            FROM AccountContactRelation 
            WHERE AccountId IN :accountIds AND Contact.Email != null
        ]) {
            if (!accountToEmailsMap.containsKey(acr.AccountId)) {
                accountToEmailsMap.put(acr.AccountId, new Set<String>());
            }
            accountToEmailsMap.get(acr.AccountId).add(acr.Contact.Email);
        }

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        for (Booking__c b : scope) {
            // Using a Set to avoid duplicate emails if the Primary Contact is also an Account Contact
            Set<String> recipientEmails = new Set<String>();

            // 1. Add Primary Contact if linked
            if (b.Contact__r.Email != null) {
                recipientEmails.add(b.Contact__r.Email);
            }

            // 2. Add All Contacts related to the Account
            if (accountToEmailsMap.containsKey(b.Account__c)) {
                recipientEmails.addAll(accountToEmailsMap.get(b.Account__c));
            }

            if (!recipientEmails.isEmpty()) {
                List<String> emailList = new List<String>(recipientEmails);
                emailsToSend.add(BookingEmailUtility.buildNotification(b, emailList));
                totalNotificationsSent += emailList.size();
            }
        }

        BookingEmailUtility.sendEmails(emailsToSend);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Batch Finished. Total Notifications Sent: ' + totalNotificationsSent);
    }
}