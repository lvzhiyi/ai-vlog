"""城市实时天气同步服务（内置坐标表 + Open-Meteo 免费气象接口）。"""
from __future__ import annotations

import httpx

CITY_COORDS: dict[str, tuple[float, float]] = {
    "上海": (31.2304, 121.4737),
    "北京": (39.9042, 116.4074),
    "杭州": (30.2741, 120.1551),
    "深圳": (22.5431, 114.0579),
    "广州": (23.1291, 113.2644),
    "成都": (30.5728, 104.0668),
    "重庆": (29.5630, 106.5516),
    "南京": (32.0603, 118.7969),
    "武汉": (30.5928, 114.3055),
    "西安": (34.3416, 108.9398),
    "苏州": (31.2989, 120.5853),
    "厦门": (24.4798, 118.0894),
    "长沙": (28.2282, 112.9388),
    "天津": (39.3434, 117.3616),
    "青岛": (36.0671, 120.3826),
    "台北": (25.0330, 121.5654),
    "香港": (22.3193, 114.1694),
    "东京": (35.6762, 139.6503),
    "纽约": (40.7128, -74.0060),
    "伦敦": (51.5074, -0.1278),
}

WMO_WEATHER_ZH: dict[int, str] = {
    0: "晴",
    1: "晴间多云",
    2: "多云",
    3: "阴",
    45: "雾",
    48: "雾",
    51: "毛毛雨",
    53: "毛毛雨",
    55: "毛毛雨",
    56: "冻毛毛雨",
    57: "冻毛毛雨",
    61: "小雨",
    63: "中雨",
    65: "大雨",
    66: "冻雨",
    67: "冻雨",
    71: "小雪",
    73: "中雪",
    75: "大雪",
    77: "小雪",
    80: "阵雨",
    81: "阵雨",
    82: "强阵雨",
    85: "阵雪",
    86: "阵雪",
    95: "雷阵雨",
    96: "雷阵雨",
    99: "雷阵雨",
}


def season_for_month(month: int) -> str:
    if month in {3, 4, 5}:
        return "spring"
    if month in {6, 7, 8}:
        return "summer"
    if month in {9, 10, 11}:
        return "autumn"
    return "winter"


def _lookup_coords(city: str, client: httpx.Client) -> tuple[float, float]:
    normalized = city.strip()
    if normalized in CITY_COORDS:
        return CITY_COORDS[normalized]
    if normalized.endswith("市") and normalized[:-1] in CITY_COORDS:
        return CITY_COORDS[normalized[:-1]]

    resp = client.get(
        "https://geocoding-api.open-meteo.com/v1/search",
        params={"name": normalized, "count": 1, "language": "zh"},
    )
    resp.raise_for_status()
    results = resp.json().get("results") or []
    if not results:
        raise RuntimeError(f"未找到城市「{city}」的地理坐标")
    first = results[0]
    return float(first["latitude"]), float(first["longitude"])


def fetch_city_weather(city: str, timeout_sec: float = 5.0) -> tuple[str, int]:
    """查询指定城市的实时天气描述与摄氏温度。"""
    if not city or not city.strip():
        raise RuntimeError("城市名称不能为空")
    try:
        with httpx.Client(timeout=timeout_sec) as client:
            lat, lon = _lookup_coords(city, client)
            resp = client.get(
                "https://api.open-meteo.com/v1/forecast",
                params={
                    "latitude": lat,
                    "longitude": lon,
                    "current": "temperature_2m,weather_code",
                    "timezone": "auto",
                },
            )
            resp.raise_for_status()
            current = resp.json().get("current") or {}
            if "temperature_2m" not in current:
                raise RuntimeError("天气服务返回缺少温度字段")
            temp_c = int(round(float(current["temperature_2m"])))
            code = int(current.get("weather_code", 2))
            weather_zh = WMO_WEATHER_ZH.get(code, "多云")
            return weather_zh, temp_c
    except httpx.HTTPError as exc:
        raise RuntimeError(f"天气服务连接失败：{exc}") from exc
