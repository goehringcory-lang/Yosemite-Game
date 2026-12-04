"""Heights and land cover of the real Yosemite, for the vista painter.

Heights: the USGS's 1 m lidar survey of the park (2019), read from its public
bucket at whatever coarseness a view needs (1 m by the railing, 4 m across the
Valley, 16 m out to the crest), and Mapzen's terrain tiles for the country
beyond the survey. Land cover: ESA WorldCover (10 m): forest, meadow, bare
rock, water, snow.

Everything is in UTM zone 11 metres (EPSG:26911), row 0 at the north edge,
and is cached in tools/vistas/cache/ (git-ignored).
"""
from __future__ import annotations

import io
import math
import os
import urllib.request

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "cache")
LIDAR = ("/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/1m/Projects/"
	"CA_YosemiteNP_2019_D19/TIFF/USGS_1M_11_x%dy%d_CA_YosemiteNP_2019_D19.tif")
TERRARIUM = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png"
WORLDCOVER = ("/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/"
	"ESA_WorldCover_10m_2021_v200_N36W120_Map.tif")
# the survey's tiles (x, y of the name: the tile spans x*10 km east, (y-1)*10 km north)
TILES_X = range(24, 31)
TILES_Y = range(416, 425)
# the far country, 32 m
FAR = (215000.0, 4120000.0, 345000.0, 4260000.0)
FAR_RES = 32.0


def _env():
	import rasterio
	return rasterio.Env(GDAL_HTTP_PROXY=os.environ.get("HTTPS_PROXY", ""), CPL_VSIL_CURL_ALLOWED_EXTENSIONS=".tif",
		GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR", GDAL_HTTP_MAX_RETRY="4", GDAL_HTTP_RETRY_DELAY="2")


def utm(lon, lat):
	"""Longitude/latitude (degrees) -> UTM zone 11 easting, northing."""
	from rasterio.warp import transform
	xs, ys = transform("EPSG:4326", "EPSG:26911", np.atleast_1d(lon).tolist(), np.atleast_1d(lat).tolist())
	if np.ndim(lon) == 0:
		return xs[0], ys[0]
	return np.array(xs), np.array(ys)


def lonlat(x, y):
	from rasterio.warp import transform
	lons, lats = transform("EPSG:26911", "EPSG:4326", np.atleast_1d(x).tolist(), np.atleast_1d(y).tolist())
	if np.ndim(x) == 0:
		return lons[0], lats[0]
	return np.array(lons), np.array(lats)


def lidar(x0: float, y0: float, x1: float, y1: float, res: int) -> np.ndarray:
	"""The survey's heights over a box (metres, snapped to res), NaN where it has none."""
	os.makedirs(CACHE, exist_ok=True)
	x0, y0, x1, y1 = (int(math.floor(v / res) * res) for v in (x0, y0, x1, y1))
	path = os.path.join(CACHE, "lidar_%d_%d_%d_%d_%d.npy" % (x0, y0, x1, y1, res))
	if os.path.exists(path):
		return np.load(path)
	import rasterio
	from rasterio.enums import Resampling
	from rasterio.windows import from_bounds
	w, h = (x1 - x0) // res, (y1 - y0) // res
	out = np.full((h, w), np.nan, np.float32)
	with _env():
		for tx in TILES_X:
			for ty in TILES_Y:
				bx0, by0, bx1, by1 = tx * 10000, (ty - 1) * 10000, (tx + 1) * 10000, ty * 10000
				ix0, iy0, ix1, iy1 = max(x0, bx0), max(y0, by0), min(x1, bx1), min(y1, by1)
				if ix1 <= ix0 or iy1 <= iy0:
					continue
				try:
					ds = rasterio.open(LIDAR % (tx, ty))
				except Exception:
					continue
				with ds:
					win = from_bounds(ix0, iy0, ix1, iy1, ds.transform)
					sh = ((iy1 - iy0) // res, (ix1 - ix0) // res)
					a = ds.read(1, window=win, out_shape=sh, resampling=Resampling.average if res > 1 else Resampling.nearest,
						boundless=True, fill_value=ds.nodata)
				a = a.astype(np.float32)
				a[a < -1000] = np.nan
				r0, c0 = (y1 - iy1) // res, (ix0 - x0) // res
				out[r0:r0 + sh[0], c0:c0 + sh[1]] = a
				print("    lidar x%dy%d at %d m: %dx%d" % (tx, ty, res, sh[1], sh[0]), flush=True)
	np.save(path, out)
	return out


def _tile(z: int, x: int, y: int) -> np.ndarray:
	from PIL import Image
	path = os.path.join(CACHE, "terrarium_%d_%d_%d.png" % (z, x, y))
	if not os.path.exists(path):
		for attempt in range(4):
			try:
				data = urllib.request.urlopen(TERRARIUM % (z, x, y), timeout=60).read()
				break
			except Exception:
				if attempt == 3:
					raise
		open(path, "wb").write(data)
	a = np.asarray(Image.open(path).convert("RGB"), np.float32)
	return a[..., 0] * 256.0 + a[..., 1] + a[..., 2] / 256.0 - 32768.0


def far() -> np.ndarray:
	"""Heights of the whole range at 32 m (terrain tiles, warped to UTM)."""
	os.makedirs(CACHE, exist_ok=True)
	path = os.path.join(CACHE, "far_32.npy")
	if os.path.exists(path):
		return np.load(path)
	from rasterio.transform import from_origin
	from rasterio.warp import Resampling, reproject
	z = 12
	lon0, lat0 = lonlat(FAR[0] - 3000, FAR[1] - 3000)
	lon1, lat1 = lonlat(FAR[2] + 3000, FAR[3] + 3000)
	lon0 -= 0.05
	lon1 += 0.05
	n = 2 ** z
	def tx(lon): return int((lon + 180.0) / 360.0 * n)
	def ty(lat): return int((1.0 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2.0 * n)
	xa, xb, ya, yb = tx(lon0), tx(lon1), ty(lat1), ty(lat0)
	mosaic = np.zeros(((yb - ya + 1) * 256, (xb - xa + 1) * 256), np.float32)
	for y in range(ya, yb + 1):
		for x in range(xa, xb + 1):
			mosaic[(y - ya) * 256:(y - ya + 1) * 256, (x - xa) * 256:(x - xa + 1) * 256] = _tile(z, x, y)
		print("    terrain tiles row %d of %d" % (y - ya + 1, yb - ya + 1), flush=True)
	world = 20037508.342789244
	px = 2 * world / (n * 256)
	src = from_origin(-world + xa * 256 * px, world - ya * 256 * px, px, px)
	w, h = int((FAR[2] - FAR[0]) / FAR_RES), int((FAR[3] - FAR[1]) / FAR_RES)
	out = np.zeros((h, w), np.float32)
	with _env():
		reproject(mosaic, out, src_transform=src, src_crs="EPSG:3857", dst_transform=from_origin(FAR[0], FAR[3], FAR_RES, FAR_RES),
			dst_crs="EPSG:26911", resampling=Resampling.bilinear)
	np.save(path, out)
	return out


def cover(x0: float, y0: float, x1: float, y1: float, res: int = 10) -> np.ndarray:
	"""WorldCover's classes over a box: 10 trees, 20 shrub, 30 grass, 60 bare,
	70 snow, 80 water, 90 wetland, 100 moss."""
	os.makedirs(CACHE, exist_ok=True)
	x0, y0, x1, y1 = (int(math.floor(v / res) * res) for v in (x0, y0, x1, y1))
	path = os.path.join(CACHE, "cover_%d_%d_%d_%d_%d.npy" % (x0, y0, x1, y1, res))
	if os.path.exists(path):
		return np.load(path)
	import rasterio
	from rasterio.transform import from_origin
	from rasterio.vrt import WarpedVRT
	from rasterio.warp import Resampling
	w, h = (x1 - x0) // res, (y1 - y0) // res
	with _env():
		with rasterio.open(WORLDCOVER) as ds:
			with WarpedVRT(ds, crs="EPSG:26911", transform=from_origin(x0, y1, res, res), width=w, height=h,
					resampling=Resampling.nearest) as vrt:
				out = vrt.read(1)
	np.save(path, out)
	return out
