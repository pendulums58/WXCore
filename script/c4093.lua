-- WX25-P3-015 真名の姫巫女　マユ
-- 【グロウ】あなたのルリグデッキから＜タマ／イオナ＞ではない、＜タマ＞か＜イオナ＞のルリグ１枚をあなたのセンタールリグの下に置く
-- 【起】エクシード５：あなたのルリグトラッシュに＜タマ＞のルリグと＜イオナ＞のルリグがそれぞれ１枚以上ある場合、あなたのルリグトラッシュから無色ではないアーツを２枚まで対象とし、それらをルリグデッキに加える。
-- 【起】《ゲーム１回》リスタート《白×0》：ターン終了時まで、対戦相手のシグニゾーン１つを消す。
local s,id=GetID()
-- ＜タマ＞か＜イオナ＞ 어느 한쪽만(＜タマ／イオナ＞ 둘 다는 아니다)
local function one_type(x) return x:IsType(TYPE_LRIG) and (x:IsLrigType(LRIG_TAMA) ~= x:IsLrigType(LRIG_IONA)) end
function s.initial_effect(c)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GROW_PROC)
  e0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(one_type,tp,LOCATION_LDECK,0,e:GetHandler())
    if chk==0 then return g:GetCount()>0 end
    Duel.PutUnder(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst(),Duel.SelectCards(tp,g,1,1))
  end)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetRange(LOCATION_LRIG)
  e1:SetExceedCost(5)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local lt=function(t) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_LRIG) and x:IsLrigType(t) end,tp,LOCATION_LTRASH,0,nil):GetCount()>0 end
    if lt(LRIG_TAMA) and lt(LRIG_IONA) then
      Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_ARTS) and x:GetColor()~=0 end,tp,LOCATION_LTRASH,0,0,2,nil)
    end
  end)
  e1:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToLrigDeck(g) end
  end)
  c:RegisterEffect(e1)
  -- 소된 존의 카드의 「場を離れたとき」는 트리거한다(FAQ 1). 그 정면은 비어 데미지(FAQ 2). 돌아오지 않는다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local z=Duel.SelectZone(tp,Duel.GetSigniZones(1-tp))
    if not z then return end
    Duel.RemoveZone(z)
    -- 「ターン終了時まで」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_PHASE_START+PHASE_END)
    e1:SetCountLimit(1)
    e1:SetOperation(function() Duel.RestoreZone(z) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
