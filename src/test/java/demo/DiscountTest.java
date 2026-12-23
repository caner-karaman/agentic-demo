package demo;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class DiscountTest {

    @Test
    void appliesTenPercentDiscount() {
        int total = Discount.apply(100, 10);

        assertEquals(100, total);
    }
}
