-- WXDi-P16-090 羅星　T・シンバル
-- 【チーム】＜うちゅうのはじまり＞
-- 【チーム常】：このシグニのパワーはあなたの場にいるルリグのレベルの合計１につき＋1000される。あなたの場にいるルリグのレベルの合計が７であるかぎり、このシグニは【シャドウ（レベル２以下のシグニ）】を得る。
-- 【常】：あなたの場に＜うちゅうのはじまり＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.lv(tp)
  local n=0
  for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do n=n+l:GetLevel() end
  return n
end
function s.initial_effect(c)
  -- [の間] 【チーム常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.IsTeam(e:GetHandlerPlayer(),"うちゅうのはじまり") end)
  e1:SetValue(function(e) return 1000*s.lv(e:GetHandlerPlayer()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) local tp=e:GetHandlerPlayer() return Duel.IsTeam(tp,"うちゅうのはじまり") and s.lv(tp)==7 end)
  e2:SetValue(function(e,x) return x~=nil and x:IsSigni() and x:GetLevel()<=2 end)
  c:RegisterEffect(e2)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_CHANGE_COLOR)
  e3:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e3:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"うちゅうのはじまり") end)
  e3:SetValue(0)
  c:RegisterEffect(e3)
end
