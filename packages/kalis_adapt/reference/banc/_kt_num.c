/* Accélérateur de koach/numerique.py : mêmes opérations, même ordre (IEEE 754, sans FMA). */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <math.h>
#include <stdint.h>
static const double SQRT2 = 1.4142135623730951, SQRT_PI = 1.7724538509055159, SQRT_2PI = 2.5066282746310002;
static double k_erfc(double x) {
    double z = (x < 0) ? -x : x, value;
    if (z < 2.0) {
        double term = z, total = z;
        for (int n = 1; n < 80; n++) { term = term * 2.0 * z * z / (double)(2 * n + 1); total += term; }
        double erf = 2.0 / SQRT_PI * exp(-z * z) * total;
        value = 1.0 - erf;
    } else {
        double f = 0.0;
        for (int k = 200; k > 0; k--) f = ((double)k / 2.0) / (z + f);
        value = exp(-z * z) / SQRT_PI / (z + f);
    }
    return (x >= 0) ? value : 2.0 - value;
}
static double k_norm_cdf(double a) { return 0.5 * k_erfc(-a / SQRT2); }
static double k_norm_ppf(double p) {
    if (p <= 0.0) return -INFINITY;
    if (p >= 1.0) return INFINITY;
    static const double a[] = {-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02,
                               1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00};
    static const double b[] = {-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02,
                               6.680131188771972e+01, -1.328068155288572e+01};
    static const double c[] = {-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00,
                               -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00};
    static const double d[] = {7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00,
                               3.754408661907416e+00};
    const double plow = 0.02425;
    double q, r, x;
    if (p < plow) {
        q = sqrt(-2.0 * log(p));
        x = (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) /
            ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1.0);
    } else if (p <= 1.0 - plow) {
        q = p - 0.5; r = q * q;
        x = (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q /
            (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1.0);
    } else {
        q = sqrt(-2.0 * log(1.0 - p));
        x = -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) /
            ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1.0);
    }
    double e = k_norm_cdf(x) - p;
    double u = e * SQRT_2PI * exp(x * x / 2.0);
    return x - u / (1.0 + x * u / 2.0);
}
static double k_next(uint32_t *s) {
    *s = *s + 0x6D2B79F5u;
    uint32_t t = *s;
    t = (t ^ (t >> 15)) * (t | 1u);
    t ^= t + (t ^ (t >> 7)) * (t | 61u);
    return (double)(t ^ (t >> 14)) / 4294967296.0;
}
static PyObject *py_erfc(PyObject *m, PyObject *o) { double x = PyFloat_AsDouble(o); if (x == -1.0 && PyErr_Occurred()) return NULL; return PyFloat_FromDouble(k_erfc(x)); }
static PyObject *py_ppf(PyObject *m, PyObject *o) { double x = PyFloat_AsDouble(o); if (x == -1.0 && PyErr_Occurred()) return NULL; return PyFloat_FromDouble(k_norm_ppf(x)); }
static PyObject *py_next(PyObject *m, PyObject *o) { uint32_t s = (uint32_t)PyLong_AsUnsignedLongMask(o); double v = k_next(&s); return Py_BuildValue("(kd)", (unsigned long)s, v); }
static PyObject *py_gauss(PyObject *m, PyObject *o) { uint32_t s = (uint32_t)PyLong_AsUnsignedLongMask(o); double u = k_next(&s); if (u < 1e-12) u = 1e-12; return Py_BuildValue("(kd)", (unsigned long)s, k_norm_ppf(u)); }
static PyMethodDef M[] = {{"erfc", py_erfc, METH_O, NULL}, {"norm_ppf", py_ppf, METH_O, NULL},
                          {"next", py_next, METH_O, NULL}, {"gauss", py_gauss, METH_O, NULL}, {NULL, NULL, 0, NULL}};
static struct PyModuleDef D = {PyModuleDef_HEAD_INIT, "_kt_num", NULL, -1, M};
PyMODINIT_FUNC PyInit__kt_num(void) { return PyModule_Create(&D); }
