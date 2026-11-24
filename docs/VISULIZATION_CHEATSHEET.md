# Cheatsheet: `Matplotlib` + Seaborn Visualization

> The goal is not to make figures, it's to understand the data and get some insights.

---

## Setup

```python
import matplotlib.pyplot as plt
import seaborn as sns

df = db.all().df()
```

---

## Single Variable

### Categorical data → Bar (counts)

```python
sns.countplot(data=df, x="kingdom")
plt.show()
```

Tells you: how many proteins per category. Spot imbalances.

### Continuous data → Histogram / KDE

```python
# histogram
sns.histplot(data=df, x="length", bins=50)

# smooth curve (KDE)
sns.kdeplot(data=df, x="length")

plt.show()
```

Tells you: the shape of the distribution.
- One peak → one population
- Two peaks → two groups hiding in the data, maybe separable

### Categorical + Continuous → grouped

```python
# distribution of length, split by label
sns.kdeplot(data=df, x="length", hue="label")
plt.show()
```

Tells you: do positives and negatives look different on this variable? If their curves separate, it could be a useful feature.

## Dodged bar chart 

## Heat maps


## conditional distribution 

## BOX plot

## Point plot 


