package demo;

public class Discount {

    public static int apply(int total, int percent) {
        return total - (int) ((long) total * percent / 100);
    }

    public static int forQuantity(int total, int quantity) {
        int percent = 0;
        if (quantity >= 10) {
            percent = 20;
        } else if (quantity >= 3) {
            percent = 10;
        }
        return total - total * percent / 100;
    }
}
