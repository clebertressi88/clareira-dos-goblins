extends RefCounted
static func valid_rows(rows:Variant)->bool:
	if not rows is Array or rows.size()>12:return false
	var seen:Dictionary={}
	for row in rows:
		if not row is Array or row.size()!=9:return false
		for value in row:
			if not (value is float or value is int) or not is_finite(float(value)):return false
		if row[0]<1 or row[0]>2000000000 or floorf(float(row[0]))!=float(row[0]) or seen.has(int(row[0])):return false
		if absf(float(row[1]))>=100000.0 or absf(float(row[3]))>=100000.0 or row[2]<-16.0 or row[2]>32.0 or absf(float(row[4]))>1000000.0:return false
		if row[5]<1 or row[5]>30 or floorf(float(row[5]))!=float(row[5]):return false
		if row[6]<0 or row[6]>120 or row[7]<0 or row[7]>45 or row[8]<0 or row[8]>90:return false
		seen[int(row[0])]=true
	return true
