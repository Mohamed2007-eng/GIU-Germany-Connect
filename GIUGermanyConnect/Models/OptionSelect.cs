using GIUGermanyConnect.Services;

namespace GIUGermanyConnect.Models;

// Data for the shared _OptionSelect dropdown.
public sealed record OptionSelect(string Name, string Placeholder, List<LookupOption> Options, bool Required = true, int? Selected = null, string? Id = null);
