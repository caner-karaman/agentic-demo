package demo;

public class Discount {

    public static int apply(int total, int percent) {
        return total - total * (percent / 100);
    }
}
