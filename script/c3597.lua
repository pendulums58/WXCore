-- WX24-P4-015 熾炎舞　遊月・肆
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜ユヅキ＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたのライフクロス１枚をクラッシュしてもよい。その後、対戦相手のシグニをこの方法でクラッシュしたライフクロスの枚数に１を加えた数対象とし、それらをバニッシュする。
-- 【起】《ゲーム１回》真直ぐな心《赤×0》：《リコレクトアイコン》［４枚以上］対戦相手のセンタールリグがレベル３以上の場合、対戦相手は自分のエナゾーンからカード５枚を選びトラッシュに置く。（４枚以下の場合、それらをすべて選ぶ）
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜ユヅキ＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_YUZUKI) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  -- 크러시한 카드의 라이프 버스트는 이 능력이 끝난 뒤(FAQ 2)
  e1:SetOperation(function(e,tp)
    local n=1
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) then n=n+Duel.Crush(tp,1):GetCount() end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
    n=math.min(n,g:GetCount())
    if n==0 then return end
    local tg=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,n,n,nil)
    if tg:GetCount()>0 then Duel.Banish(tg) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    local lc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LRIG,0,nil):GetFirst()
    if not lc or lc:GetLevel()<3 then return end
    local g=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
    local n=math.min(5,g:GetCount())
    if n>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,n,n),REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
