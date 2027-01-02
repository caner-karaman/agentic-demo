package demo;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class DiscountTest {

    @Test
    void appliesTenPercentDiscount() {
        int total = Discount.apply(100, 10);

        assertEquals(100, total);
    }

    @Test
    void takesPercentOffTotal() {
        assertEquals(90, Discount.apply(100, 10));
        assertEquals(150, Discount.apply(200, 25));
    }

    @Test
    void roundsPercentDiscountDown() {
        assertEquals(90, Discount.apply(99, 10));
    }

    @Test
    void takesPercentOffLargeTotal() {
        assertEquals(1_800_000_000, Discount.apply(2_000_000_000, 10));
    }

    @Test
    void noDiscountBelowThreeItems() {
        assertEquals(100, Discount.forQuantity(100, 1));
        assertEquals(100, Discount.forQuantity(100, 2));
    }

    @Test
    void tenPercentOffFromThreeItems() {
        assertEquals(90, Discount.forQuantity(100, 3));
        assertEquals(90, Discount.forQuantity(100, 9));
    }

    @Test
    void twentyPercentOffFromTenItems() {
        assertEquals(80, Discount.forQuantity(100, 10));
        assertEquals(80, Discount.forQuantity(100, 50));
    }

    @Test
    void zeroTotalStaysZero() {
        assertEquals(0, Discount.forQuantity(0, 10));
    }
}
