package ejemplo;

public class Calculo {
    public static double importeTotal(double[] lineas) {
        double total = 0;
        for (double l : lineas) {
            total += l;
        }
        return total;
    }
}
