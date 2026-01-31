public class BookingEmailUtility {
    
    public static Messaging.SingleEmailMessage buildNotification(Booking__c booking, List<String> emailAddresses) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(emailAddresses);
        
        // Requirement: Notification includes status, address, and company [cite: 50]
        mail.setSubject('Delivery Notification - ' + booking.Status__c);
        mail.setPlainTextBody(
            'Your delivery details are as follows:\n' +
            'Status: ' + booking.Status__c + '\n' +
            'Delivery Address: ' + booking.Delivery_Address__c + '\n' +
            'Logistic Company: ' + booking.Logistic_Company__c
        );
        
        return mail;
    }

    public static void sendEmails(List<Messaging.SingleEmailMessage> emails) {
        if (emails != null && !emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }
}