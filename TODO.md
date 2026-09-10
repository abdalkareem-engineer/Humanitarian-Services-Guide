# TODO

## Plan to fix DropdownButton assertion in ReportScreen

1. Change `DropdownButtonFormField<ServiceModel>` to use `String serviceId` as value.
2. Update state: replace `_selectedService` with `_selectedServiceId` (type `String?`).
3. Update `initialValue/currentValue`, `items`, `onChanged`, and `validator` accordingly.
4. Update `_submit()` to call `submitReport(serviceId: _selectedServiceId!)`.
5. Update `_resetForm()` to keep `widget.preselectedService?.id`.
6. Run Flutter analyzer/tests (or `flutter run`) to confirm the assertion is gone.

