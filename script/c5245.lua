-- WXDi-P05-069 翠将　リトルジョン
-- 【常】：あなたの場かエナゾーンに《翠将姫　ロビンフッド》があるかぎり、このシグニのパワーは＋5000される。
-- 【常】：あなたの《翠将姫　ロビンフッド》は「【常】：このシグニがアタックする場合、代わりにあなたのシグニを２体まで裏向きにしてアタックし、このターン終了時、これによって裏向きにしたシグニを、同じ場所にシグニがない場合、表向きにする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(4938) end,e:GetHandlerPlayer(),LOCATION_SZONE+LOCATION_ENA,0,nil):GetCount()>0
  end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  -- 근사(誤表記 수정 문구, 2021-08-27): 어택할 때 다른 시그니를 2체까지 뒷면(그 존의 【シード】 층, WXDi-P01-040과 같다)으로 하고,
  -- 그래서 다른 시그니가 없어졌으면 ロビンフッド가 얻는 「アタックしたとき」를 이어서 처리한다(어택 선언 전에 바꾸는 창이 코어에 없다)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local others=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,h)
    if others:GetCount()==0 or others:GetCount()>2 or not Duel.SelectYesNo(tp) then return end
    local down={}
    for x in others:Iter() do if Duel.SetSeed(x,tp,x:GetZone()) then down[#down+1]=x end end
    if #down>0 then
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      e1:SetCode(EVENT_TURN_END)
      e1:SetCountLimit(1)
      e1:SetOperation(function() for _,x in ipairs(down) do if x:IsLocation(LOCATION_SEED) then Duel.Bloom(x) end end end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
    if Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,h):GetCount()>0 then return end
    if not Duel.CanPayEna(tp,"{G}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}{C}") then return end
    local og=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if og:GetCount()>0 then Duel.SendToEna(og) end
  end)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x:IsCardName(4938) end)
  e2:SetLabelObject(g)
  c:RegisterEffect(e2)
end
